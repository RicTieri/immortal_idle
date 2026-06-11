class LearningPath {
  const LearningPath({
    required this.id,
    required this.name,
    required this.rewardType,
    required this.subjects,
  });

  factory LearningPath.fromEntry(String id, Map<String, dynamic> json) {
    final subjects = json['subjects'] as Map<String, dynamic>? ?? {};
    return LearningPath(
      id: json['id'] as String? ?? id,
      name: json['name'] as String? ?? id,
      rewardType: json['reward_type'] as String? ?? 'xp',
      subjects: subjects.entries
          .map(
            (entry) => LearningSubject.fromEntry(
              entry.key,
              entry.value as Map<String, dynamic>? ?? <String, dynamic>{},
            ),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final String name;
  final String rewardType;
  final List<LearningSubject> subjects;
}

class LearningSubject {
  const LearningSubject({
    required this.id,
    required this.name,
    required this.areas,
  });

  factory LearningSubject.fromEntry(String id, Map<String, dynamic> json) {
    final areas = json['areas'] as Map<String, dynamic>? ?? {};
    return LearningSubject(
      id: json['id'] as String? ?? id,
      name: json['name'] as String? ?? id,
      areas: areas.entries
          .map(
            (entry) => LearningArea.fromEntry(
              entry.key,
              entry.value as Map<String, dynamic>? ?? <String, dynamic>{},
            ),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final String name;
  final List<LearningArea> areas;
}

class LearningArea {
  const LearningArea({
    required this.id,
    required this.name,
    required this.modules,
  });

  factory LearningArea.fromEntry(String id, Map<String, dynamic> json) {
    final modules = json['modules'] as Map<String, dynamic>? ?? {};
    return LearningArea(
      id: json['id'] as String? ?? id,
      name: json['name'] as String? ?? id,
      modules: modules.entries
          .map(
            (entry) => LearningModule.fromEntry(
              entry.key,
              entry.value as Map<String, dynamic>? ?? <String, dynamic>{},
            ),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final String name;
  final List<LearningModule> modules;
}

class LearningModule {
  const LearningModule({
    required this.id,
    required this.name,
    required this.achievementTitle,
    required this.achievementDescription,
    required this.icon,
    required this.rewardType,
  });

  factory LearningModule.fromEntry(String id, Map<String, dynamic> json) {
    final name = json['name'] as String? ?? id;
    return LearningModule(
      id: json['id'] as String? ?? id,
      name: name,
      achievementTitle:
          json['achievement_title'] as String? ?? 'Dominio di $name',
      achievementDescription:
          json['achievement_description'] as String? ??
          'Hai completato tutti i nodi fondamentali del modulo $name.',
      icon: json['icon'] as String? ?? 'workspace_premium',
      rewardType: json['reward_type'] as String? ?? 'xp',
    );
  }

  final String id;
  final String name;
  final String achievementTitle;
  final String achievementDescription;
  final String icon;
  final String rewardType;
}
