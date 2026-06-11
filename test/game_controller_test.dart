import 'package:flutter_test/flutter_test.dart';
import 'package:immortal_idle/data/game_content.dart';
import 'package:immortal_idle/data/learning_tree_content.dart';
import 'package:immortal_idle/models/game_state.dart';
import 'package:immortal_idle/models/quest_reward.dart';
import 'package:immortal_idle/services/game_controller.dart';
import 'package:immortal_idle/services/save_service.dart';

void main() {
  group('GameController', () {
    test('genera Qi nel tempo e acquista una tecnica', () async {
      final controller = GameController(_MemorySaveService(), startLoop: false);
      await controller.initialize();

      controller.advance(const Duration(seconds: 8));
      expect(controller.state.qi, 10);

      controller.purchase(techniques.first);
      expect(controller.state.techniqueLevel('slow_breath'), 1);
      expect(controller.qiPerSecond, 2.5);
    });

    test('meditare non riduce Armonia', () async {
      final controller = GameController(_MemorySaveService(), startLoop: false);
      await controller.initialize();
      final initialHarmony = controller.state.harmony;

      controller.meditate();

      expect(controller.state.harmony, initialHarmony);
    });

    test('Wu-Wei puo essere usato una volta ogni 30 secondi', () async {
      var now = DateTime(2026, 5, 23, 12);
      final savedState = GameState.initial()
        ..yin = 80
        ..yang = 20;
      final controller = GameController(
        _MemorySaveService(savedState),
        now: () => now,
        startLoop: false,
      );
      await controller.initialize();

      controller.practiceWuWei();

      expect(controller.canPracticeWuWei, isFalse);
      expect(controller.wuWeiCooldownRemaining, const Duration(seconds: 30));
      expect(controller.wuWeiCooldownProgress, 1);
      expect(controller.state.yin, 65);
      expect(controller.state.yang, 35);
      expect(controller.state.stability, 30.6);

      controller.practiceWuWei();

      expect(controller.state.yin, 65);
      expect(controller.state.yang, 35);
      expect(controller.state.stability, 30.6);

      now = now.add(const Duration(seconds: 15));

      expect(controller.canPracticeWuWei, isFalse);
      expect(controller.wuWeiCooldownRemaining, const Duration(seconds: 15));
      expect(controller.wuWeiCooldownProgress, .5);

      now = now.add(const Duration(seconds: 15));

      expect(controller.canPracticeWuWei, isTrue);
      expect(controller.wuWeiCooldownRemaining, Duration.zero);
      expect(controller.wuWeiCooldownProgress, 0);

      controller.practiceWuWei();

      expect(controller.state.yin, 57.5);
      expect(controller.state.yang, 42.5);
    });

    test('Respiro vigoroso applica un bonus produzione temporaneo', () async {
      var now = DateTime(2026, 5, 23, 12);
      final controller = GameController(
        _MemorySaveService(),
        now: () => now,
        startLoop: false,
      );
      await controller.initialize();
      final baseQiPerSecond = controller.qiPerSecond;

      controller.vigorousBreath();

      expect(controller.isVigorousBreathActive, isTrue);
      expect(controller.vigorousBreathRemaining, const Duration(minutes: 2));
      expect(controller.vigorousBreathProgress, 1);
      expect(controller.qiPerSecond, baseQiPerSecond * 1.3);
      expect(controller.state.qi, 0);
      expect(controller.state.stability, 30);
      expect(controller.state.yin, 50);
      expect(controller.state.yang, 50);

      now = now.add(const Duration(minutes: 1));

      expect(controller.vigorousBreathRemaining, const Duration(minutes: 1));
      expect(controller.vigorousBreathProgress, .5);

      now = now.add(const Duration(minutes: 1, seconds: 1));

      expect(controller.isVigorousBreathActive, isFalse);
      expect(controller.vigorousBreathRemaining, Duration.zero);
      expect(controller.vigorousBreathProgress, 0);
      expect(controller.qiPerSecond, baseQiPerSecond);
    });

    test('Stabilita e Armonia restano entro 0 e 100', () {
      final state = GameState.initial()
        ..stability = 150
        ..yin = -20
        ..yang = 140;

      expect(state.stability, 100);
      expect(state.yin, 0);
      expect(state.yang, 100);
      expect(state.harmony, inInclusiveRange(0, 100));
    });

    test(
      'le Vie usano risorse diverse per sbloccare il learning tree',
      () async {
        final controller = GameController(
          _MemorySaveService(),
          startLoop: false,
        );
        await controller.initialize();

        controller.applyQuestReward(QuestReward.forPath('knowledge', 50));
        controller.applyQuestReward(QuestReward.forPath('world', 30));
        controller.applyQuestReward(QuestReward.forPath('self', 20));

        expect(controller.state.xp, 50);
        expect(controller.state.shen, 30);
        expect(controller.state.jing, 20);

        final root = learningTreeNodes.firstWhere(
          (node) => node.id == 'knowledge_observe',
        );
        final next = learningTreeNodes.firstWhere(
          (node) => node.id == 'knowledge_causes',
        );

        expect(controller.unlockLearningTreeNode(root), isTrue);
        expect(controller.unlockLearningTreeNode(next), isTrue);
        expect(controller.state.xp, 10);
        expect(
          controller.state.completedLearningTreeNodeIds,
          containsAll(<String>{'knowledge_observe', 'knowledge_causes'}),
        );
      },
    );

    test(
      'applica la produzione offline rispettando lo stato salvato',
      () async {
        final now = DateTime(2026, 5, 23, 12);
        final savedState = GameState.initial(
          now: now.subtract(const Duration(minutes: 1)),
        );
        final controller = GameController(
          _MemorySaveService(savedState),
          now: () => now,
          startLoop: false,
        );

        await controller.initialize();

        expect(controller.state.qi, 75);
        expect(controller.offlineSummary, contains('75 Qi'));
      },
    );

    test(
      'Silenzio della Montagna aumenta il ratio di guadagno offline',
      () async {
        final now = DateTime(2026, 5, 23, 12);
        final savedState = GameState.initial(
          now: now.subtract(const Duration(minutes: 1)),
        )..techniqueLevels['mountain_silence'] = 5;
        final controller = GameController(
          _MemorySaveService(savedState),
          now: () => now,
          startLoop: false,
        );

        await controller.initialize();

        expect(controller.offlineMultiplier, 1.1);
        expect(controller.state.qi, 82.5);
      },
    );

    test('la produzione offline non ha limite massimo di tempo', () async {
      final now = DateTime(2026, 5, 23, 12);
      final savedState = GameState.initial(
        now: now.subtract(const Duration(hours: 3)),
      )..techniqueLevels['rooted_posture'] = 50;
      final controller = GameController(
        _MemorySaveService(savedState),
        now: () => now,
        startLoop: false,
      );

      await controller.initialize();

      expect(controller.state.qi, 13500);
      expect(controller.offlineSummary, contains('3 h 0 min'));
    });

    test('Dantian Calmo e Meridiani Sottili usano scaling ridotto', () async {
      final savedState = GameState.initial()
        ..techniqueLevels['calm_dantian'] = 10
        ..techniqueLevels['subtle_meridians'] = 10;
      final controller = GameController(
        _MemorySaveService(savedState),
        startLoop: false,
      );
      await controller.initialize();

      expect(controller.qiPerSecond, 1.5);
      expect(controller.breakthroughChance, 72.5);
    });

    test('un breakthrough riuscito avanza lo stadio e consuma Qi', () async {
      final savedState = GameState.initial()..qi = 100;
      final controller = GameController(
        _MemorySaveService(savedState),
        roll: () => 0,
        startLoop: false,
      );
      await controller.initialize();

      controller.attemptBreakthrough();

      expect(controller.stageName, 'Corpo Mortale II');
      expect(controller.state.qi, 0);
      expect(controller.state.breakthroughFailures, 0);
    });

    test(
      'un fallimento lieve conserva il cammino e aumenta la chance',
      () async {
        final savedState = GameState.initial()..qi = 100;
        final controller = GameController(
          _MemorySaveService(savedState),
          roll: () => 1,
          startLoop: false,
        );
        await controller.initialize();
        final initialChance = controller.breakthroughChance;

        controller.attemptBreakthrough();

        expect(controller.stageName, 'Corpo Mortale I');
        expect(controller.state.qi, 75);
        expect(controller.state.breakthroughFailures, 1);
        expect(controller.breakthroughChance, initialChance + 5);
      },
    );

    test('Postura Radicata resta acquistabile oltre il livello 19', () async {
      final savedState = GameState.initial()
        ..qi = 1000000
        ..techniqueLevels['rooted_posture'] = 19;
      final controller = GameController(
        _MemorySaveService(savedState),
        startLoop: false,
      );
      await controller.initialize();
      final rootedPosture = techniques.firstWhere(
        (technique) => technique.id == 'rooted_posture',
      );

      expect(controller.canAfford(rootedPosture), isTrue);

      controller.purchase(rootedPosture);

      expect(controller.state.techniqueLevel('rooted_posture'), 20);
      expect(
        controller.maxQi,
        greaterThanOrEqualTo(controller.costOf(rootedPosture)),
      );
    });

    test('i breakthrough procedono oltre i regni predefiniti', () async {
      final savedState = GameState.initial()
        ..qi = 1000000000
        ..realmIndex = 7
        ..stageIndex = 2
        ..stability = 100
        ..yin = 50
        ..yang = 50
        ..techniqueLevels['rooted_posture'] = 150;
      final controller = GameController(
        _MemorySaveService(savedState),
        roll: () => 0,
        startLoop: false,
      );
      await controller.initialize();

      expect(controller.requirement, isNotNull);
      expect(controller.nextStageName, 'Cielo Immortale 1 I');

      controller.attemptBreakthrough();

      expect(controller.stageName, 'Cielo Immortale 1 I');
    });
  });
}

class _MemorySaveService implements SaveService {
  _MemorySaveService([this.savedState]);

  GameState? savedState;

  @override
  Future<GameState?> load() async {
    final state = savedState;
    return state == null ? null : GameState.fromJson(state.toJson());
  }

  @override
  Future<void> save(GameState state) async {
    savedState = GameState.fromJson(state.toJson());
  }
}
