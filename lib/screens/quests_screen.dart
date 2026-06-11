import 'package:flutter/material.dart';

import '../data/cultivation_paths.dart';
import '../models/cultivation_path.dart';
import '../models/learning_content.dart';
import '../models/learning_node.dart';
import '../models/learning_quest.dart';
import '../models/quest_reward.dart';
import '../services/ai_backend_client.dart';
import '../services/daily_quest_generator.dart';
import '../services/game_controller.dart';
import '../services/learning_content_repository.dart';
import '../services/user_progress_repository.dart';
import '../widgets/game_widgets.dart';
import 'quest_reader_screen.dart';

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({
    super.key,
    required this.controller,
    required this.selectedPathId,
    this.onReaderOpenChanged,
    this.onReaderBottomBarChanged,
  });

  final GameController controller;
  final String selectedPathId;
  final ValueChanged<bool>? onReaderOpenChanged;
  final ValueChanged<Widget?>? onReaderBottomBarChanged;

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  static const _readerFadeDuration = Duration(milliseconds: 260);

  final AiBackendClient _client = AiBackendClient();
  final LearningContentRepository _contentRepository =
      LearningContentRepository();
  final UserProgressRepository _progressRepository = UserProgressRepository();
  late final DailyQuestGenerator _dailyQuestGenerator = DailyQuestGenerator(
    progressRepository: _progressRepository,
  );
  final Set<String> _completedQuestIds = <String>{};
  final Map<String, LearningNode> _nodesById = <String, LearningNode>{};
  List<LearningQuest> _quests = <LearningQuest>[];
  LearningQuest? _openedQuest;
  bool _loading = true;
  String? _message;

  List<LearningQuest> get _visibleQuests {
    return _quests
        .where(
          (quest) =>
              quest.pathId == widget.selectedPathId &&
              !_completedQuestIds.contains(quest.id) &&
              !widget.controller.state.completedLearningTreeNodeIds.contains(
                quest.nodeId,
              ),
        )
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _loadDailyQuests();
  }

  @override
  void didUpdateWidget(covariant QuestsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedPathId != widget.selectedPathId) {
      _openedQuest = null;
      _notifyReaderOpenChanged(false);
      _notifyReaderBottomBarChanged(null);
    }
  }

  @override
  void dispose() {
    _notifyReaderOpenChanged(false);
    _notifyReaderBottomBarChanged(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final openedQuest = _openedQuest;
    if (openedQuest != null) {
      return AnimatedSwitcher(
        duration: _readerFadeDuration,
        reverseDuration: _readerFadeDuration,
        transitionBuilder: _fadeTransition,
        child: QuestReaderScreen(
          client: _client,
          localContentLoader: _loadContentForNodeId,
          quest: openedQuest,
          alreadyCompleted: _completedQuestIds.contains(openedQuest.id),
          onClose: _closeQuest,
          onCompleted: (reward) => _completeQuest(openedQuest, reward),
          onBottomBarChanged: (bottomBar) =>
              _notifyReaderBottomBarChanged(bottomBar),
        ),
      );
    }
    final quests = _visibleQuests;
    return AnimatedSwitcher(
      duration: _readerFadeDuration,
      reverseDuration: _readerFadeDuration,
      transitionBuilder: _fadeTransition,
      child: ListView(
        key: const Key('questsPage'),
        padding: const EdgeInsets.fromLTRB(2, 22, 2, 22),
        children: [
          const SizedBox(height: 15),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(top: 42),
                child: CircularProgressIndicator(strokeWidth: 1.5),
              ),
            )
          else if (quests.isEmpty)
            _EmptyQuestState(
              message: _message ?? 'Nessuna pratica disponibile.',
            )
          else ...[
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _message!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: .58),
                  ),
                ),
              ),
            ...quests.map(
              (quest) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LearningQuestCard(
                  quest: quest,
                  path: _pathById(quest.pathId),
                  completed: _completedQuestIds.contains(quest.id),
                  onOpen: () => _openQuest(quest),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _loadDailyQuests() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    final nodes = await _contentRepository.loadNodes();
    final completedQuestIds = await _progressRepository.loadCompletedQuestIds();
    final quests = await _dailyQuestGenerator.questsForDate(
      date: DateTime.now(),
      nodes: nodes,
      completedNodeIds: widget.controller.state.completedLearningTreeNodeIds,
      completedQuestIds: completedQuestIds,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _completedQuestIds
        ..clear()
        ..addAll(completedQuestIds);
      _nodesById
        ..clear()
        ..addEntries(nodes.map((node) => MapEntry(node.id, node)));
      _quests = quests;
      _loading = false;
      _message = quests.isEmpty
          ? 'Nessun nodo disponibile oggi. Controlla prerequisiti e contenuti esportati.'
          : null;
    });
  }

  Future<LearningContent?> _loadContentForNodeId(String nodeId) async {
    final node = _nodesById[nodeId];
    if (node == null) {
      return null;
    }
    return _contentRepository.contentForNode(node);
  }

  void _openQuest(LearningQuest quest) {
    _notifyReaderOpenChanged(true);
    setState(() => _openedQuest = quest);
  }

  void _closeQuest() {
    setState(() => _openedQuest = null);
    _notifyReaderOpenChanged(false);
    _notifyReaderBottomBarChanged(null);
  }

  Future<void> _completeQuest(LearningQuest quest, QuestReward reward) async {
    if (_completedQuestIds.contains(quest.id)) {
      return;
    }
    widget.controller.applyQuestReward(reward);
    widget.controller.completeLearningNode(quest.nodeId);
    setState(() {
      _completedQuestIds.add(quest.id);
      _quests = _quests
          .map(
            (item) =>
                item.id == quest.id ? item.copyWith(status: 'completed') : item,
          )
          .toList(growable: false);
    });
    await Future.wait(<Future<void>>[
      _progressRepository.saveCompletedQuest(quest.id),
      _progressRepository.saveCompletedNode(quest.nodeId),
    ]);
    if (!mounted) {
      return;
    }
    await _loadDailyQuests();
  }

  Widget _fadeTransition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      child: child,
    );
  }

  CultivationPath _pathById(String pathId) {
    return cultivationPaths.firstWhere((path) => path.id == pathId);
  }

  void _notifyReaderOpenChanged(bool open) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onReaderOpenChanged?.call(open);
    });
  }

  void _notifyReaderBottomBarChanged(Widget? bottomBar) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onReaderBottomBarChanged?.call(bottomBar);
    });
  }
}

class _LearningQuestCard extends StatelessWidget {
  const _LearningQuestCard({
    required this.quest,
    required this.path,
    required this.completed,
    required this.onOpen,
  });

  final LearningQuest quest;
  final CultivationPath path;
  final bool completed;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final muted = Colors.white.withValues(alpha: completed ? .45 : .68);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: completed ? .56 : 1,
      child: InkCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  path.name,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: .55),
                    letterSpacing: .6,
                  ),
                ),
                const Spacer(),
                Text(
                  _difficultyLabel(quest.difficulty),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: muted),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              quest.title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Colors.white.withValues(alpha: completed ? .62 : .9),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              quest.description,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: muted, height: 1.35),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.hourglass_empty_rounded, size: 14, color: muted),
                const SizedBox(width: 4),
                Text(
                  '${quest.estimatedMinutes} min',
                  style: _metaStyle(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _rewardLabel(quest.reward),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _metaStyle(context),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.tonal(
                  key: Key('open_${quest.id}'),
                  onPressed: onOpen,
                  child: Text(completed ? 'Rileggi' : 'Inizia'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  TextStyle? _metaStyle(BuildContext context) {
    return Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Colors.white.withValues(alpha: .66),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  String _difficultyLabel(String difficulty) {
    return switch (difficulty) {
      'medium' => 'Media',
      'hard' => 'Difficile',
      _ => 'Facile',
    };
  }

  String _rewardLabel(QuestReward reward) {
    return reward.displayLabel;
  }
}

class _EmptyQuestState extends StatelessWidget {
  const _EmptyQuestState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 42),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Colors.white.withValues(alpha: .62),
        ),
      ),
    );
  }
}
