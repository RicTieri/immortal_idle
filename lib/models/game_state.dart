class GameState {
  GameState({
    required this.qi,
    required this.realmIndex,
    required this.stageIndex,
    required this.shen,
    required this.xp,
    required this.jing,
    required double yin,
    required double yang,
    required double stability,
    required this.totalQiGenerated,
    required this.techniqueLevels,
    required this.completedLearningTreeNodeIds,
    required this.breakthroughFailures,
    required this.lastSavedAt,
    this.vigorousBreathEndsAt,
    this.wuWeiAvailableAt,
  }) : _yin = yin.clamp(0, 100).toDouble(),
       _yang = yang.clamp(0, 100).toDouble(),
       _stability = stability.clamp(0, 100).toDouble();

  factory GameState.initial({DateTime? now}) {
    return GameState(
      qi: 0,
      realmIndex: 0,
      stageIndex: 0,
      shen: 0,
      xp: 0,
      jing: 0,
      yin: 50,
      yang: 50,
      stability: 30,
      totalQiGenerated: 0,
      techniqueLevels: <String, int>{},
      completedLearningTreeNodeIds: <String>{},
      breakthroughFailures: 0,
      lastSavedAt: now ?? DateTime.now(),
      vigorousBreathEndsAt: null,
      wuWeiAvailableAt: null,
    );
  }

  factory GameState.fromJson(Map<String, dynamic> json) {
    final rawLevels = json['techniqueLevels'] as Map<String, dynamic>? ?? {};
    final rawCompletedNodes =
        json['completedLearningTreeNodeIds'] as List<dynamic>? ?? <dynamic>[];
    return GameState(
      qi: (json['qi'] as num?)?.toDouble() ?? 0,
      realmIndex: (json['realmIndex'] as num?)?.toInt() ?? 0,
      stageIndex: (json['stageIndex'] as num?)?.toInt() ?? 0,
      shen: (json['shen'] as num?)?.toInt() ?? 0,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      jing: (json['jing'] as num?)?.toInt() ?? 0,
      yin: (json['yin'] as num?)?.toDouble() ?? 50,
      yang: (json['yang'] as num?)?.toDouble() ?? 50,
      stability: (json['stability'] as num?)?.toDouble() ?? 30,
      totalQiGenerated: (json['totalQiGenerated'] as num?)?.toDouble() ?? 0,
      techniqueLevels: rawLevels.map(
        (key, value) => MapEntry(key, (value as num).toInt()),
      ),
      completedLearningTreeNodeIds: rawCompletedNodes
          .whereType<String>()
          .toSet(),
      breakthroughFailures:
          (json['breakthroughFailures'] as num?)?.toInt() ?? 0,
      lastSavedAt:
          DateTime.tryParse(json['lastSavedAt'] as String? ?? '') ??
          DateTime.now(),
      vigorousBreathEndsAt: DateTime.tryParse(
        json['vigorousBreathEndsAt'] as String? ?? '',
      ),
      wuWeiAvailableAt: DateTime.tryParse(
        json['wuWeiAvailableAt'] as String? ?? '',
      ),
    );
  }

  double qi;
  int realmIndex;
  int stageIndex;
  int shen;
  int xp;
  int jing;
  double _yin;
  double _yang;
  double _stability;
  double totalQiGenerated;
  Map<String, int> techniqueLevels;
  Set<String> completedLearningTreeNodeIds;
  int breakthroughFailures;
  DateTime lastSavedAt;
  DateTime? vigorousBreathEndsAt;
  DateTime? wuWeiAvailableAt;

  double get yin => _yin;

  set yin(double value) {
    _yin = value.clamp(0, 100).toDouble();
  }

  double get yang => _yang;

  set yang(double value) {
    _yang = value.clamp(0, 100).toDouble();
  }

  double get stability => _stability;

  set stability(double value) {
    _stability = value.clamp(0, 100).toDouble();
  }

  double get harmony => (100 - (yin - yang).abs()).clamp(0, 100);

  int techniqueLevel(String id) => techniqueLevels[id] ?? 0;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'qi': qi,
    'realmIndex': realmIndex,
    'stageIndex': stageIndex,
    'shen': shen,
    'xp': xp,
    'jing': jing,
    'yin': yin,
    'yang': yang,
    'stability': stability,
    'totalQiGenerated': totalQiGenerated,
    'techniqueLevels': techniqueLevels,
    'completedLearningTreeNodeIds': completedLearningTreeNodeIds.toList(),
    'breakthroughFailures': breakthroughFailures,
    'lastSavedAt': lastSavedAt.toIso8601String(),
    'vigorousBreathEndsAt': vigorousBreathEndsAt?.toIso8601String(),
    'wuWeiAvailableAt': wuWeiAvailableAt?.toIso8601String(),
  };
}
