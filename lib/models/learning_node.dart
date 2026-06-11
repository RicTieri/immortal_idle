class LearningNode {
  const LearningNode({
    required this.id,
    required this.pathId,
    required this.subjectId,
    required this.areaId,
    required this.moduleId,
    required this.title,
    required this.shortDescription,
    required this.learningObjective,
    required this.difficulty,
    required this.estimatedMinutes,
    required this.nodeType,
    required this.prerequisites,
    required this.tags,
    required this.rewardType,
    required this.rewardAmount,
  });

  factory LearningNode.fromJson(Map<String, dynamic> json) {
    final difficulty = (json['difficulty'] as num?)?.toInt() ?? 1;
    return LearningNode(
      id: json['id'] as String? ?? '',
      pathId: json['path_id'] as String? ?? 'sapere',
      subjectId: json['subject_id'] as String? ?? '',
      areaId: json['area_id'] as String? ?? '',
      moduleId: json['module_id'] as String? ?? '',
      title: json['title'] as String? ?? 'Nodo',
      shortDescription: json['short_description'] as String? ?? '',
      learningObjective: json['learning_objective'] as String? ?? '',
      difficulty: difficulty,
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 8,
      nodeType: json['node_type'] as String? ?? 'concept',
      prerequisites: _stringList(json['prerequisites']),
      tags: _stringList(json['tags']),
      rewardType:
          json['reward_type'] as String? ?? _rewardTypeForPath(json['path_id']),
      rewardAmount: (json['reward_amount'] as num?)?.toInt() ?? difficulty * 10,
    );
  }

  final String id;
  final String pathId;
  final String subjectId;
  final String areaId;
  final String moduleId;
  final String title;
  final String shortDescription;
  final String learningObjective;
  final int difficulty;
  final int estimatedMinutes;
  final String nodeType;
  final List<String> prerequisites;
  final List<String> tags;
  final String rewardType;
  final int rewardAmount;

  static List<String> _stringList(Object? value) {
    return (value as List<dynamic>? ?? <dynamic>[]).whereType<String>().toList(
      growable: false,
    );
  }

  static String _rewardTypeForPath(Object? pathId) {
    return switch (pathId) {
      'mondo' || 'world' => 'shen',
      'se' || 'self' => 'essenza',
      _ => 'xp',
    };
  }
}
