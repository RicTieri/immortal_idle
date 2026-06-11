class ModuleAchievement {
  const ModuleAchievement({
    required this.id,
    required this.pathId,
    required this.subjectId,
    required this.areaId,
    required this.moduleId,
    required this.title,
    required this.description,
    required this.totalNodes,
    required this.completedNodes,
    required this.totalRewardValue,
    required this.rewardType,
    required this.unlocked,
  });

  final String id;
  final String pathId;
  final String subjectId;
  final String areaId;
  final String moduleId;
  final String title;
  final String description;
  final int totalNodes;
  final int completedNodes;
  final int totalRewardValue;
  final String rewardType;
  final bool unlocked;

  double get progress =>
      totalNodes == 0 ? 0 : (completedNodes / totalNodes).clamp(0.0, 1.0);

  bool get started => completedNodes > 0;
}
