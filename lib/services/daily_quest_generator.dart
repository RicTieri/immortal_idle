import '../models/learning_node.dart';
import '../models/learning_quest.dart';
import '../models/quest_reward.dart';
import 'user_progress_repository.dart';

class DailyQuestGenerator {
  const DailyQuestGenerator({required this.progressRepository});

  static const int targetActiveQuestsPerPath = 3;
  static const List<String> _pathIds = <String>['sapere', 'mondo', 'se'];

  final UserProgressRepository progressRepository;

  Future<List<LearningQuest>> questsForDate({
    required DateTime date,
    required List<LearningNode> nodes,
    required Set<String> completedNodeIds,
    required Set<String> completedQuestIds,
  }) async {
    final saved = (await progressRepository.loadDailyQuests(date))
        .map(
          (quest) => quest.copyWith(
            status:
                completedQuestIds.contains(quest.id) ||
                    completedNodeIds.contains(quest.nodeId)
                ? 'completed'
                : quest.status,
          ),
        )
        .toList(growable: true);
    final usedNodeIds = saved.map((quest) => quest.nodeId).toSet();
    final available = nodes
        .where((node) => _isAvailable(node, completedNodeIds))
        .where((node) => !usedNodeIds.contains(node.id))
        .toList(growable: true);

    for (final pathId in _pathIds) {
      final appPathId = _appPathId(pathId);
      var activeForPath = saved
          .where(
            (quest) =>
                quest.pathId == appPathId &&
                quest.status != 'completed' &&
                !completedNodeIds.contains(quest.nodeId),
          )
          .length;
      while (activeForPath < targetActiveQuestsPerPath) {
        final node = _takeFirstAvailableForPath(available, pathId);
        if (node == null) {
          break;
        }
        saved.add(_questFromNode(date, node));
        usedNodeIds.add(node.id);
        activeForPath++;
      }
    }

    final quests = saved.toList(growable: false);
    await progressRepository.saveDailyQuests(date, quests);
    return quests;
  }

  bool _isAvailable(LearningNode node, Set<String> completedNodeIds) {
    return !completedNodeIds.contains(node.id) &&
        node.prerequisites.every(completedNodeIds.contains);
  }

  LearningNode? _takeFirstAvailableForPath(
    List<LearningNode> available,
    String pathId,
  ) {
    for (var index = 0; index < available.length; index++) {
      final node = available[index];
      if (node.pathId == pathId) {
        return available.removeAt(index);
      }
    }
    return null;
  }

  LearningQuest _questFromNode(DateTime date, LearningNode node) {
    final dateId =
        '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
    final appPathId = _appPathId(node.pathId);
    return LearningQuest(
      id: 'daily_${dateId}_${node.id}',
      nodeId: node.id,
      pathId: appPathId,
      subjectId: node.subjectId,
      areaId: node.areaId,
      moduleId: node.moduleId,
      title: node.title,
      topic: node.learningObjective,
      description: node.shortDescription,
      estimatedMinutes: node.estimatedMinutes,
      difficulty: _difficultyLabel(node.difficulty),
      rewardType: node.rewardType,
      rewardAmount: node.rewardAmount,
      reward: QuestReward.forType(node.rewardType, node.rewardAmount),
    );
  }

  String _difficultyLabel(int difficulty) {
    if (difficulty >= 5) {
      return 'hard';
    }
    if (difficulty >= 3) {
      return 'medium';
    }
    return 'easy';
  }

  String _appPathId(String pathId) {
    return switch (pathId) {
      'sapere' => 'knowledge',
      'mondo' => 'world',
      'se' => 'self',
      _ => pathId,
    };
  }
}
