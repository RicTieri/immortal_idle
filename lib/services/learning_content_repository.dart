import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/learning_catalog.dart';
import '../models/learning_content.dart';
import '../models/learning_node.dart';
import '../models/lesson.dart';

class LearningContentRepository {
  static const String catalogAssetPath = 'assets/data/catalog.json';
  static const String nodesAssetPath = 'assets/data/learning_nodes.json';
  static const String lessonsAssetPath = 'assets/data/lessons.json';

  Future<List<LearningPath>> loadCatalog() async {
    final payload = await _loadJsonMap(catalogAssetPath);
    final paths = payload['paths'] as Map<String, dynamic>? ?? {};
    return paths.entries
        .map(
          (entry) => LearningPath.fromEntry(
            entry.key,
            entry.value as Map<String, dynamic>? ?? <String, dynamic>{},
          ),
        )
        .toList(growable: false);
  }

  Future<List<LearningNode>> loadNodes() async {
    final payload = await _loadJsonList(nodesAssetPath);
    return payload
        .whereType<Map<String, dynamic>>()
        .map(LearningNode.fromJson)
        .where((node) => node.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<Lesson>> loadLessons() async {
    final payload = await _loadJsonList(lessonsAssetPath);
    return payload
        .whereType<Map<String, dynamic>>()
        .map(Lesson.fromJson)
        .where((lesson) => lesson.nodeId.isNotEmpty)
        .toList(growable: false);
  }

  Future<Lesson?> getLessonByNodeId(String nodeId) async {
    final lessons = await loadLessons();
    for (final lesson in lessons) {
      if (lesson.nodeId == nodeId) {
        return lesson;
      }
    }
    return null;
  }

  Future<List<LearningNode>> getNodesByModule(String moduleId) async {
    final nodes = await loadNodes();
    return nodes
        .where((node) => node.moduleId == moduleId)
        .toList(growable: false);
  }

  Future<List<LearningNode>> getNodesByPath(String pathId) async {
    final nodes = await loadNodes();
    return nodes
        .where((node) => _appPathId(node.pathId) == pathId)
        .toList(growable: false);
  }

  Future<LearningContent> contentForNode(LearningNode node) async {
    final lesson = await getLessonByNodeId(node.id);
    if (lesson == null) {
      return fallbackContentForNode(node);
    }
    return _contentFromLesson(lesson);
  }

  LearningContent fallbackContentForNode(LearningNode node) {
    return LearningContent(
      id: 'fallback-${node.id}',
      questId: node.id,
      title: node.title,
      introduction: node.shortDescription,
      sections: <LearningSection>[
        LearningSection(
          heading: 'Obiettivo',
          body: node.learningObjective.isEmpty
              ? node.shortDescription
              : node.learningObjective,
        ),
      ],
      keyIdeas: node.tags,
      comprehensionQuestion: 'Che cosa hai compreso da questo nodo?',
      expectedConcepts: node.tags,
      shortSummary: node.shortDescription,
    );
  }

  Future<List<dynamic>> _loadJsonList(String path) async {
    try {
      final raw = await rootBundle.loadString(path);
      final decoded = jsonDecode(raw);
      return decoded is List<dynamic> ? decoded : <dynamic>[];
    } on Object {
      return <dynamic>[];
    }
  }

  Future<Map<String, dynamic>> _loadJsonMap(String path) async {
    try {
      final raw = await rootBundle.loadString(path);
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } on Object {
      return <String, dynamic>{};
    }
  }

  LearningContent _contentFromLesson(Lesson lesson) {
    final sections = <LearningSection>[
      LearningSection(heading: 'Spiegazione', body: lesson.coreExplanation),
      if (lesson.formula != null && lesson.formula!.trim().isNotEmpty)
        LearningSection(heading: 'Formula', body: lesson.formula!),
      LearningSection(heading: 'Esempio', body: lesson.example),
      LearningSection(heading: 'Sintesi', body: lesson.summary),
    ];
    return LearningContent(
      id: 'content-${lesson.nodeId}',
      questId: lesson.nodeId,
      title: lesson.title,
      introduction: lesson.intro,
      sections: sections,
      keyIdeas: lesson.keyConcepts,
      comprehensionQuestion: lesson.reflectionQuestion,
      expectedConcepts: lesson.keyConcepts,
      shortSummary: lesson.summary,
    );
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
