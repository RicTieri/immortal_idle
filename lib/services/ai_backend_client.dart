import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/comprehension_check.dart';
import '../models/learning_content.dart';
import '../models/learning_quest.dart';

class AiBackendClient {
  AiBackendClient({http.Client? httpClient, String? baseUrl})
    : _httpClient = httpClient ?? http.Client(),
      baseUrl = baseUrl ?? defaultBaseUrl;

  static const _physicalAndroidBaseUrl = 'http://10.0.0.13:8000';

  static String get defaultBaseUrl {
    const override = String.fromEnvironment('AI_BACKEND_BASE_URL');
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

  Future<LearningContent> generateLearningContent(LearningQuest quest) async {
    try {
      final response =
          await _post('/ai/generate-learning-content', <String, dynamic>{
            'questId': quest.id,
            'pathId': quest.pathId,
            'title': quest.title,
            'topic': quest.topic,
            'description': quest.description,
            'estimatedMinutes': quest.estimatedMinutes,
          });
      return LearningContent.fromJson(response);
    } on Object {
      return _mockLearningContent(quest);
    }
  }

  LearningContent mockLearningContentFallback(LearningQuest quest) {
    return _mockLearningContent(quest);
  }

  Future<ComprehensionCheck> checkAnswer({
    required String questId,
    required String question,
    required List<String> expectedConcepts,
    required String userAnswer,
  }) async {
    try {
      final response = await _post('/ai/check-answer', <String, dynamic>{
        'questId': questId,
        'question': question,
        'expectedConcepts': expectedConcepts,
        'userAnswer': userAnswer,
      });
      return ComprehensionCheck.fromJson(response);
    } on Object {
      return _mockCheckAnswer(expectedConcepts, userAnswer);
    }
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await _httpClient.post(
      uri,
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiBackendException('Backend error ${response.statusCode}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  LearningContent _mockLearningContent(LearningQuest quest) {
    return LearningContent(
      id: 'content-${quest.id}',
      questId: quest.id,
      title: quest.title,
      introduction:
          'Leggi con calma. Questa pratica serve a trasformare una nozione in comprensione.',
      sections: <LearningSection>[
        LearningSection(
          heading: quest.topic,
          body:
              '${quest.description} Cerca il nucleo del tema e il contesto che lo rende significativo.',
        ),
        const LearningSection(
          heading: 'Comprensione',
          body:
              'Spiegare con parole proprie aiuta a distinguere memoria, intuizione e reale padronanza.',
        ),
      ],
      keyIdeas: const <String>['idea centrale', 'contesto', 'relazioni'],
      comprehensionQuestion:
          'Che cosa hai compreso e quali relazioni tra idee ti sembrano essenziali?',
      expectedConcepts: const <String>[
        'idea centrale',
        'contesto',
        'relazioni',
      ],
      shortSummary:
          'Comprendere significa collegare tema, contesto e relazioni principali.',
    );
  }

  ComprehensionCheck _mockCheckAnswer(
    List<String> expectedConcepts,
    String answer,
  ) {
    final normalized = answer.toLowerCase();
    final matched = expectedConcepts
        .where((concept) => normalized.contains(concept.toLowerCase()))
        .toList(growable: false);
    if (answer.trim().length < 40) {
      return const ComprehensionCheck(
        passed: false,
        score: .25,
        feedback: 'Risposta troppo breve: rileggi e aggiungi piu concretezza.',
        missingConcepts: <String>[],
        misconceptions: <String>['Risposta generica.'],
        suggestedRevision:
            'Aggiungi più dettagli e collega almeno un concetto chiave.',
      );
    }
    final understood = matched.length >= expectedConcepts.length - 1;
    return ComprehensionCheck(
      passed: understood,
      score: understood ? .88 : .62,
      feedback: understood
          ? 'Comprensione solida: puoi completare la pratica.'
          : 'Buona base: manca ancora qualche concetto atteso.',
      missingConcepts: expectedConcepts
          .where((concept) => !matched.contains(concept))
          .toList(growable: false),
      misconceptions: const <String>[],
      suggestedRevision: understood
          ? ''
          : 'Riprova includendo i concetti mancanti nella tua spiegazione.',
    );
  }
}

class AiBackendException implements Exception {
  const AiBackendException(this.message);

  final String message;

  @override
  String toString() => message;
}
