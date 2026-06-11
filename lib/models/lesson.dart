class Lesson {
  const Lesson({
    required this.nodeId,
    required this.title,
    required this.intro,
    required this.coreExplanation,
    required this.formula,
    required this.example,
    required this.summary,
    required this.keyConcepts,
    required this.reflectionQuestion,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      nodeId: json['node_id'] as String? ?? '',
      title: json['title'] as String? ?? 'Lezione',
      intro: json['intro'] as String? ?? '',
      coreExplanation: json['core_explanation'] as String? ?? '',
      formula: json['formula'] as String?,
      example: json['example'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      keyConcepts: _stringList(json['key_concepts']),
      reflectionQuestion:
          json['reflection_question'] as String? ?? 'Che cosa hai compreso?',
    );
  }

  final String nodeId;
  final String title;
  final String intro;
  final String coreExplanation;
  final String? formula;
  final String example;
  final String summary;
  final List<String> keyConcepts;
  final String reflectionQuestion;

  static List<String> _stringList(Object? value) {
    return (value as List<dynamic>? ?? <dynamic>[]).whereType<String>().toList(
      growable: false,
    );
  }
}
