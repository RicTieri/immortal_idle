class ComprehensionCheck {
  const ComprehensionCheck({
    required this.passed,
    required this.score,
    required this.feedback,
    required this.missingConcepts,
    required this.misconceptions,
    required this.suggestedRevision,
  });

  factory ComprehensionCheck.fromJson(Map<String, dynamic> json) {
    final score = (json['score'] as num?)?.toDouble() ?? 0;
    return ComprehensionCheck(
      passed: json['passed'] as bool? ?? score >= .7,
      score: score.clamp(0.0, 1.0),
      feedback: json['feedback'] as String? ?? '',
      missingConcepts: _stringList(json['missing_concepts']),
      misconceptions: _stringList(json['misconceptions']),
      suggestedRevision: json['suggested_revision'] as String? ?? '',
    );
  }

  final bool passed;
  final double score;
  final String feedback;
  final List<String> missingConcepts;
  final List<String> misconceptions;
  final String suggestedRevision;

  bool get canComplete => passed;

  double get rewardMultiplier => passed ? 1 : 0;

  int get scorePercent => (score * 100).round().clamp(0, 100);

  static List<String> _stringList(Object? value) {
    return (value as List<dynamic>? ?? <dynamic>[]).whereType<String>().toList(
      growable: false,
    );
  }
}
