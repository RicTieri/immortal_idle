class LearningSection {
  const LearningSection({required this.heading, required this.body});

  factory LearningSection.fromJson(Map<String, dynamic> json) {
    return LearningSection(
      heading: json['heading'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  final String heading;
  final String body;
}

class LearningContent {
  const LearningContent({
    required this.id,
    required this.questId,
    required this.title,
    required this.introduction,
    required this.sections,
    required this.keyIdeas,
    required this.comprehensionQuestion,
    required this.expectedConcepts,
    required this.shortSummary,
  });

  factory LearningContent.fromJson(Map<String, dynamic> json) {
    final sections = json['sections'] as List<dynamic>? ?? <dynamic>[];
    return LearningContent(
      id: json['id'] as String? ?? '',
      questId: json['questId'] as String? ?? '',
      title: json['title'] as String? ?? 'Pratica',
      introduction: json['introduction'] as String? ?? '',
      sections: sections
          .whereType<Map<String, dynamic>>()
          .map(LearningSection.fromJson)
          .toList(growable: false),
      keyIdeas: _stringList(json['keyIdeas']),
      comprehensionQuestion:
          json['comprehensionQuestion'] as String? ?? 'Che cosa hai compreso?',
      expectedConcepts: _stringList(json['expectedConcepts']),
      shortSummary: json['shortSummary'] as String? ?? '',
    );
  }

  final String id;
  final String questId;
  final String title;
  final String introduction;
  final List<LearningSection> sections;
  final List<String> keyIdeas;
  final String comprehensionQuestion;
  final List<String> expectedConcepts;
  final String shortSummary;

  static List<String> _stringList(Object? value) {
    return (value as List<dynamic>? ?? <dynamic>[]).whereType<String>().toList(
      growable: false,
    );
  }
}
