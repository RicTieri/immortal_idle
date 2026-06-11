import '../models/learning_catalog.dart';
import '../models/learning_node.dart';
import '../models/module_achievement.dart';

class AchievementService {
  const AchievementService();

  List<ModuleAchievement> moduleAchievements({
    required List<LearningPath> catalog,
    required List<LearningNode> nodes,
    required Set<String> completedNodeIds,
    String? appPathId,
  }) {
    final achievements = <ModuleAchievement>[];
    for (final path in catalog) {
      if (appPathId != null && _appPathId(path.id) != appPathId) {
        continue;
      }
      for (final subject in path.subjects) {
        for (final area in subject.areas) {
          for (final module in area.modules) {
            final moduleNodes = nodes
                .where(
                  (node) =>
                      node.pathId == path.id &&
                      node.subjectId == subject.id &&
                      node.areaId == area.id &&
                      node.moduleId == module.id,
                )
                .toList(growable: false);
            if (moduleNodes.isEmpty) {
              continue;
            }
            final completed = moduleNodes
                .where((node) => completedNodeIds.contains(node.id))
                .length;
            achievements.add(
              ModuleAchievement(
                id: '${path.id}_${subject.id}_${area.id}_${module.id}',
                pathId: _appPathId(path.id),
                subjectId: subject.id,
                areaId: area.id,
                moduleId: module.id,
                title: module.achievementTitle,
                description: module.achievementDescription,
                totalNodes: moduleNodes.length,
                completedNodes: completed,
                totalRewardValue: moduleNodes.fold<int>(
                  0,
                  (sum, node) => sum + node.rewardAmount,
                ),
                rewardType: module.rewardType,
                unlocked: completed == moduleNodes.length,
              ),
            );
          }
        }
      }
    }
    return achievements;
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
