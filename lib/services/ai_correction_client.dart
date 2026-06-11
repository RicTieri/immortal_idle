import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/comprehension_check.dart';
import '../models/learning_content.dart';
import '../models/learning_quest.dart';

class AiCorrectionClient {
  AiCorrectionClient({http.Client? httpClient, String? baseUrl})
    : _httpClient = httpClient ?? http.Client(),
      baseUrl = baseUrl ?? _defaultBaseUrl;

  static const _physicalAndroidBaseUrl = 'http://10.0.0.13:8000';

  static String get _defaultBaseUrl {
    const override = String.fromEnvironment('AI_CORRECTION_BASE_URL');
    if (override.isNotEmpty) {
      return override;
    }
    if (kIsWeb) {
      return 'http://localhost:8000';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => _physicalAndroidBaseUrl,
      TargetPlatform.iOS || TargetPlatform.macOS => 'http://localhost:8000',
      TargetPlatform.linux || TargetPlatform.windows => 'http://localhost:8000',
      _ => 'http://localhost:8000',
    };
  }

  final http.Client _httpClient;
  final String baseUrl;

  Future<ComprehensionCheck> checkAnswer({
    required LearningQuest quest,
    required LearningContent content,
    required String userAnswer,
  }) async {
    if (userAnswer.trim().isEmpty) {
      return const ComprehensionCheck(
        passed: false,
        score: 0,
        feedback: 'Scrivi una risposta prima di verificare.',
        missingConcepts: <String>[],
        misconceptions: <String>[],
        suggestedRevision:
            'Aggiungi almeno una spiegazione personale di ciò che hai compreso.',
      );
    }
    try {
      final uri = Uri.parse('$baseUrl/api/check-answer');
      final response = await _httpClient
          .post(
            uri,
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{
              'node_id': quest.nodeId,
              'lesson_title': content.title,
              'learning_objective': quest.topic,
              'lesson_summary': _lessonSummary(content),
              'key_concepts': content.expectedConcepts,
              'reflection_question': content.comprehensionQuestion,
              'user_answer': userAnswer,
            }),
          )
          .timeout(const Duration(seconds: 35));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _backendFailure(response);
      }
      return ComprehensionCheck.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on TimeoutException {
      return _networkFailure(
        'La verifica sta impiegando troppo tempo. Controlla che Ollama sia attivo e riprova.',
      );
    } on AiCorrectionException catch (error) {
      return _networkFailure(error.message);
    } on Object {
      return _networkFailure(
        'Non riesco a raggiungere il correttore locale su $baseUrl. Avvia il backend con uvicorn o configura AI_CORRECTION_BASE_URL.',
      );
    }
  }

  String _lessonSummary(LearningContent content) {
    if (content.shortSummary.trim().isNotEmpty) {
      return content.shortSummary;
    }
    final sectionText = content.sections
        .map((section) => '${section.heading}: ${section.body}')
        .join('\n');
    return [
      content.introduction,
      sectionText,
    ].where((part) => part.trim().isNotEmpty).join('\n');
  }

  ComprehensionCheck _networkFailure(String feedback) {
    return ComprehensionCheck(
      passed: false,
      score: 0,
      feedback: feedback,
      missingConcepts: const <String>[],
      misconceptions: const <String>[],
      suggestedRevision:
          'Quando il backend locale è disponibile, invia di nuovo la risposta.',
    );
  }

  ComprehensionCheck _backendFailure(http.Response response) {
    var detail = 'Backend error ${response.statusCode}.';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['detail'] != null) {
        detail = decoded['detail'].toString();
      }
    } on Object {
      if (response.body.trim().isNotEmpty) {
        detail = response.body.trim();
      }
    }
    return ComprehensionCheck(
      passed: false,
      score: 0,
      feedback: 'Il correttore locale ha risposto con errore: $detail',
      missingConcepts: const <String>[],
      misconceptions: const <String>[],
      suggestedRevision:
          'Controlla che Ollama sia avviato e che il modello configurato sia disponibile.',
    );
  }
}

class AiCorrectionException implements Exception {
  const AiCorrectionException(this.message);

  final String message;

  @override
  String toString() => message;
}
