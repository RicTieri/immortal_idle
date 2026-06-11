import 'package:flutter_test/flutter_test.dart';
import 'package:immortal_idle/models/learning_node.dart';
import 'package:immortal_idle/services/daily_quest_generator.dart';
import 'package:immortal_idle/services/user_progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('genera tre quest attive per ogni via dai nodi disponibili', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final generator = DailyQuestGenerator(
      progressRepository: UserProgressRepository(),
    );
    final nodes = <LearningNode>[
      for (var index = 1; index <= 3; index++) ...[
        _node('sapere_$index', 'sapere'),
        _node('mondo_$index', 'mondo'),
        _node('se_$index', 'se'),
      ],
      _node('sapere_locked', 'sapere', prerequisites: <String>['missing']),
    ];

    final quests = await generator.questsForDate(
      date: DateTime(2026, 5, 27),
      nodes: nodes,
      completedNodeIds: <String>{},
      completedQuestIds: <String>{},
    );

    expect(quests, hasLength(9));
    expect(quests.where((quest) => quest.pathId == 'knowledge'), hasLength(3));
    expect(quests.where((quest) => quest.pathId == 'world'), hasLength(3));
    expect(quests.where((quest) => quest.pathId == 'self'), hasLength(3));
    expect(quests.map((quest) => quest.id), everyElement(startsWith('daily_')));
  });

  test('mantiene gli slot attivi rimpiazzando le quest completate', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final generator = DailyQuestGenerator(
      progressRepository: UserProgressRepository(),
    );
    final date = DateTime(2026, 5, 27);
    final nodes = <LearningNode>[
      for (var index = 1; index <= 4; index++) _node('sapere_$index', 'sapere'),
    ];

    final first = await generator.questsForDate(
      date: date,
      nodes: nodes,
      completedNodeIds: <String>{},
      completedQuestIds: <String>{},
    );
    final completedQuest = first.first;
    final second = await generator.questsForDate(
      date: date,
      nodes: nodes,
      completedNodeIds: <String>{completedQuest.nodeId},
      completedQuestIds: <String>{completedQuest.id},
    );

    expect(first, hasLength(3));
    expect(second, hasLength(4));
    expect(
      second.where(
        (quest) => quest.pathId == 'knowledge' && quest.status != 'completed',
      ),
      hasLength(3),
    );
    expect(second.any((quest) => quest.nodeId == 'sapere_4'), isTrue);
    expect(
      second.firstWhere((quest) => quest.id == completedQuest.id).status,
      'completed',
    );
  });
}

LearningNode _node(
  String id,
  String pathId, {
  List<String> prerequisites = const <String>[],
}) {
  return LearningNode(
    id: id,
    pathId: pathId,
    subjectId: 'subject',
    areaId: 'area',
    moduleId: 'module',
    title: id,
    shortDescription: 'Descrizione breve per $id',
    learningObjective: 'Comprendere $id',
    difficulty: 2,
    estimatedMinutes: 8,
    nodeType: 'concept',
    prerequisites: prerequisites,
    tags: const <String>['tag'],
    rewardType: 'xp',
    rewardAmount: 20,
  );
}
