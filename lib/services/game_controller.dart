import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/game_content.dart';
import '../models/game_state.dart';
import '../models/learning_tree_node.dart';
import '../models/quest_reward.dart';
import '../models/realm.dart';
import '../models/technique.dart';
import 'save_service.dart';

class GameController extends ChangeNotifier {
  static const Duration vigorousBreathDuration = Duration(minutes: 2);
  static const double vigorousBreathBonus = .30;
  static const Duration wuWeiCooldown = Duration(seconds: 30);

  GameController(
    this._saveService, {
    DateTime Function()? now,
    double Function()? roll,
    this.startLoop = true,
  }) : _now = now ?? DateTime.now,
       _roll = roll ?? Random().nextDouble;

  final SaveService _saveService;
  final DateTime Function() _now;
  final double Function() _roll;
  final bool startLoop;

  late GameState _state;
  Timer? _timer;
  DateTime? _lastTickAt;
  int _ticksSinceSave = 0;
  bool isReady = false;
  String message = 'Il frammento di giada attende il tuo primo respiro.';
  String? offlineSummary;
  String? storageWarning;

  GameState get state => _state;

  Realm get realm => realms[_state.realmIndex.clamp(0, realms.length - 1)];

  String get stageName => _stageNameAt(progressIndex);

  int get progressIndex => (_state.realmIndex * 3) + _state.stageIndex;

  bool get hasNextStage => true;

  String get nextStageName => _stageNameAt(progressIndex + 1);

  BreakthroughRequirement? get requirement => _requirementAt(progressIndex);

  double get maxQi {
    final rooted = _techniqueById('rooted_posture');
    final level = _state.techniqueLevel(rooted.id);
    final linearCapacity = 100 + (level * rooted.effectValue);
    final nextCapacityCost = rooted.costAtLevel(level) * 1.1;
    return max(linearCapacity, nextCapacityCost).toDouble();
  }

  double get harmonyMultiplier {
    final harmony = _state.harmony;
    if (harmony >= 90) {
      return 1.25;
    }
    if (harmony >= 70) {
      return 1.10;
    }
    if (harmony >= 50) {
      return 1;
    }
    if (harmony >= 30) {
      return .90;
    }
    return .75;
  }

  double get qiPerSecond {
    final flatProduction = 1 + _state.techniqueLevel('slow_breath');
    final techniqueMultiplier =
        1 +
        (_state.techniqueLevel('calm_dantian') *
            _techniqueById('calm_dantian').effectValue);
    final realmMultiplier = 1 + (_state.realmIndex * .20);
    final breathMultiplier = isVigorousBreathActive
        ? 1 + vigorousBreathBonus
        : 1.0;
    return flatProduction *
        techniqueMultiplier *
        realmMultiplier *
        harmonyMultiplier *
        breathMultiplier;
  }

  bool get isVigorousBreathActive {
    final endsAt = _state.vigorousBreathEndsAt;
    return endsAt != null && _now().isBefore(endsAt);
  }

  Duration get vigorousBreathRemaining {
    final endsAt = _state.vigorousBreathEndsAt;
    if (endsAt == null) {
      return Duration.zero;
    }
    final remaining = endsAt.difference(_now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  double get vigorousBreathProgress =>
      (vigorousBreathRemaining.inMilliseconds /
              vigorousBreathDuration.inMilliseconds)
          .clamp(0.0, 1.0);

  bool get canPracticeWuWei => wuWeiCooldownRemaining == Duration.zero;

  Duration get wuWeiCooldownRemaining {
    final availableAt = _state.wuWeiAvailableAt;
    if (availableAt == null) {
      return Duration.zero;
    }
    final remaining = availableAt.difference(_now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  double get wuWeiCooldownProgress =>
      (wuWeiCooldownRemaining.inMilliseconds / wuWeiCooldown.inMilliseconds)
          .clamp(0.0, 1.0);

  double get offlineMultiplier =>
      1 +
      (_state.techniqueLevel('mountain_silence') *
          _techniqueById('mountain_silence').effectValue);

  double get breakthroughChance {
    final chance =
        35 +
        (_state.stability * .25) +
        (_state.harmony * .20) +
        (_state.techniqueLevel('subtle_meridians') *
            _techniqueById('subtle_meridians').effectValue) +
        (_state.breakthroughFailures * 5) -
        (_state.realmIndex * 8);
    return chance.clamp(5, 95);
  }

  bool get canAttemptBreakthrough {
    final target = requirement;
    return target != null &&
        _state.qi >= target.qi &&
        _state.stability >= target.stability &&
        _state.harmony >= target.harmony;
  }

  Future<void> initialize() async {
    final now = _now();
    GameState? loadedState;
    try {
      loadedState = await _saveService.load();
    } on Object {
      storageWarning =
          'Salvataggio locale non disponibile. Riavvia completamente l app.';
    }
    _state = loadedState ?? GameState.initial(now: now);
    _normalizeState();
    if (loadedState != null) {
      _applyOfflineProgress(now);
    }
    _state.qi = _state.qi.clamp(0, maxQi);
    _lastTickAt = now;
    isReady = true;
    if (startLoop) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
    notifyListeners();
    unawaited(_save());
  }

  void tick() {
    final now = _now();
    final elapsed = now.difference(_lastTickAt ?? now);
    _lastTickAt = now;
    advance(elapsed);
    _ticksSinceSave++;
    if (_ticksSinceSave >= 10) {
      _ticksSinceSave = 0;
      unawaited(_save());
    }
  }

  void advance(Duration duration) {
    if (!isReady || duration.inMilliseconds <= 0) {
      return;
    }
    _gainQi(qiPerSecond * duration.inMilliseconds / 1000);
    notifyListeners();
  }

  void meditate() {
    _gainQi(qiPerSecond * 2);
    _state.stability = (_state.stability + .15).clamp(0, 100);
    message = 'Il respiro diventa sottile. Il Qi si raccoglie.';
    _changed();
  }

  void vigorousBreath() {
    _state.vigorousBreathEndsAt = _now().add(vigorousBreathDuration);
    message = 'Il respiro vigoroso alimenta il Qi per due minuti.';
    _changed();
  }

  void practiceWuWei() {
    if (!canPracticeWuWei) {
      return;
    }
    final difference = _state.yin - _state.yang;
    _state.yin = (_state.yin - (difference / 4)).clamp(0, 100);
    _state.yang = 100 - _state.yin;
    _state.stability = (_state.stability + .6).clamp(0, 100);
    _state.wuWeiAvailableAt = _now().add(wuWeiCooldown);
    message = 'Senza forzare, Yin e Yang tornano a cercarsi.';
    _changed();
  }

  bool canAfford(Technique technique) => _state.qi >= costOf(technique);

  int learningResourceForPath(String pathId) {
    return switch (pathId) {
      'world' => _state.shen,
      'self' => _state.jing,
      _ => _state.xp,
    };
  }

  double costOf(Technique technique) =>
      technique.costAtLevel(_state.techniqueLevel(technique.id));

  void purchase(Technique technique) {
    final cost = costOf(technique);
    if (_state.qi < cost) {
      return;
    }
    _state.qi -= cost;
    _state.techniqueLevels[technique.id] =
        _state.techniqueLevel(technique.id) + 1;
    message = 'La tecnica ${technique.name} si radica piu profondamente.';
    _changed();
  }

  void applyQuestReward(QuestReward reward) {
    _state.shen += reward.shen;
    _state.xp += reward.xp;
    _state.jing += reward.jing;
    message = 'La comprensione lascia una traccia nel cammino.';
    _changed();
  }

  void completeLearningNode(String nodeId) {
    if (_state.completedLearningTreeNodeIds.add(nodeId)) {
      _changed();
    }
  }

  bool canUnlockLearningTreeNode(LearningTreeNode node) {
    if (_state.completedLearningTreeNodeIds.contains(node.id)) {
      return false;
    }
    final prerequisitesMet = node.prerequisiteIds.every(
      _state.completedLearningTreeNodeIds.contains,
    );
    return prerequisitesMet &&
        learningResourceForPath(node.pathId) >= node.xpCost;
  }

  bool unlockLearningTreeNode(LearningTreeNode node) {
    if (!canUnlockLearningTreeNode(node)) {
      return false;
    }
    switch (node.pathId) {
      case 'world':
        _state.shen -= node.xpCost;
      case 'self':
        _state.jing -= node.xpCost;
      default:
        _state.xp -= node.xpCost;
    }
    _state.completedLearningTreeNodeIds.add(node.id);
    message = 'Un ramo della Via si apre: ${node.title}.';
    _changed();
    return true;
  }

  void attemptBreakthrough() {
    final target = requirement;
    if (target == null || !canAttemptBreakthrough) {
      return;
    }

    if (_roll() <= breakthroughChance / 100) {
      _state.qi -= target.qi;
      final newProgress = progressIndex + 1;
      _state.realmIndex = newProgress ~/ 3;
      _state.stageIndex = newProgress % 3;
      _state.breakthroughFailures = 0;
      _state.stability = (_state.stability + 2).clamp(0, 100);
      message = 'Un nodo invisibile si scioglie. Il Qi attraversa il limite.';
    } else {
      _state.qi = max(0, _state.qi - (target.qi * .25));
      _state.breakthroughFailures++;
      message = 'La soglia resiste. La comprensione cresce.';
    }
    _changed();
  }

  void _applyOfflineProgress(DateTime now) {
    final elapsed = now.difference(_state.lastSavedAt);
    if (elapsed.inSeconds <= 0) {
      return;
    }
    final gained = _gainQi(qiPerSecond * elapsed.inSeconds * offlineMultiplier);
    if (gained > 0) {
      offlineSummary =
          'Nel silenzio hai raccolto ${_format(gained)} Qi '
          'in ${_formatDuration(elapsed)}.';
      message = 'La pratica e continuata anche in tua assenza.';
    }
  }

  double _gainQi(double amount) {
    final availableSpace = max(0, maxQi - _state.qi).toDouble();
    final gained = min(amount, availableSpace).toDouble();
    _state.qi += gained;
    _state.totalQiGenerated += gained;
    return gained;
  }

  void _changed() {
    notifyListeners();
    unawaited(_save());
  }

  Future<void> _save() async {
    _state.lastSavedAt = _now();
    try {
      await _saveService.save(_state);
    } on Object {
      if (storageWarning == null) {
        storageWarning =
            'Salvataggio locale non disponibile. Riavvia completamente l app.';
        notifyListeners();
      }
    }
  }

  void _normalizeState() {
    _state.realmIndex = max(0, _state.realmIndex);
    _state.stageIndex = _state.stageIndex.clamp(0, 2);
    _state.yin = _state.yin.clamp(0, 100);
    _state.yang = (100 - _state.yin).clamp(0, 100);
    _state.stability = _state.stability.clamp(0, 100);
    _state.breakthroughFailures = max(0, _state.breakthroughFailures);
  }

  String _roman(int number) =>
      const <int, String>{1: 'I', 2: 'II', 3: 'III'}[number]!;

  String _stageNameAt(int progress) {
    final realmIndex = progress ~/ 3;
    final stageIndex = progress % 3;
    return '${_realmNameAt(realmIndex)} ${_roman(stageIndex + 1)}';
  }

  String _realmNameAt(int realmIndex) {
    if (realmIndex < realms.length) {
      return realms[realmIndex].name;
    }
    return 'Cielo Immortale ${realmIndex - realms.length + 1}';
  }

  BreakthroughRequirement _requirementAt(int progress) {
    if (progress < breakthroughs.length) {
      return breakthroughs[progress];
    }
    final stepsBeyond = progress - breakthroughs.length + 1;
    final base = breakthroughs.last;
    return BreakthroughRequirement(
      qi: base.qi * pow(1.75, stepsBeyond).toDouble(),
      stability: min(95, base.stability + stepsBeyond * 3).toDouble(),
      harmony: min(95, base.harmony + stepsBeyond * 2).toDouble(),
    );
  }

  Technique _techniqueById(String id) =>
      techniques.firstWhere((technique) => technique.id == id);

  String _format(double value) => value.toStringAsFixed(value < 10 ? 1 : 0);

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours} h ${duration.inMinutes.remainder(60)} min';
    }
    return '${duration.inMinutes} min';
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (isReady) {
      unawaited(_save());
    }
    super.dispose();
  }
}
