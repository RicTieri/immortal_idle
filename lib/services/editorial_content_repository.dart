import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/learning_content.dart';
import '../models/learning_quest.dart';
import '../models/quest_reward.dart';

class EditorialContentRepository {
  static const String nodesAssetPath = 'assets/data/learning_nodes.json';
  static const String lessonsAssetPath = 'assets/data/lessons.json';
  static const Map<String, String> _pathIdMap = <String, String>{
    'sapere': 'knowledge',
    'mondo': 'world',
    'se': 'self',
    'knowledge': 'knowledge',
    'world': 'world',
    'self': 'self',
  };

  Future<List<LearningQuest>> loadQuests() async {
    final payload = await _loadJsonList(nodesAssetPath);
    return payload
        .whereType<Map<String, dynamic>>()
        .map(_questFromNode)
        .where((quest) => quest.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<LearningContent?> loadContentForQuest(LearningQuest quest) async {
    final payload = await _loadJsonList(lessonsAssetPath);
    final lesson = payload.whereType<Map<String, dynamic>>().firstWhere(
      (item) => item['node_id'] == quest.id,
      orElse: () => <String, dynamic>{},
    );
    if (lesson.isEmpty) {
      return null;
    }
    return _contentFromLesson(quest, lesson);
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

  LearningQuest _questFromNode(Map<String, dynamic> node) {
    final pathId = _pathIdForNode(node);
    final difficulty = _intValue(node['difficulty'], fallback: 1).clamp(1, 5);
    final estimatedMinutes = _intValue(
      node['estimated_minutes'],
      fallback: 10,
    ).clamp(1, 90);
    final rewardAmount = 8 + (difficulty * 4) + (estimatedMinutes ~/ 5);
    return LearningQuest(
      id: node['id'] as String? ?? '',
      nodeId: node['id'] as String? ?? '',
      pathId: pathId,
      subjectId: node['subject_id'] as String? ?? '',
      areaId: node['area_id'] as String? ?? '',
      moduleId: node['module_id'] as String? ?? '',
      title: node['title'] as String? ?? 'Pratica',
      topic:
          node['learning_objective'] as String? ??
          node['title'] as String? ??
          'Comprensione',
      description: node['short_description'] as String? ?? '',
      estimatedMinutes: estimatedMinutes,
      difficulty: _difficultyLabel(difficulty),
      rewardType: node['reward_type'] as String? ?? _rewardTypeForPath(pathId),
      rewardAmount: (node['reward_amount'] as num?)?.toInt() ?? rewardAmount,
      reward: QuestReward.forType(
        node['reward_type'] as String? ?? _rewardTypeForPath(pathId),
        (node['reward_amount'] as num?)?.toInt() ?? rewardAmount,
      ),
    );
  }

  LearningContent _contentFromLesson(
    LearningQuest quest,
    Map<String, dynamic> lesson,
  ) {
    final formula = lesson['formula'] as String?;
    final keyConcepts = _stringList(lesson['key_concepts']);
    return LearningContent(
      id: 'content-${quest.id}',
      questId: quest.id,
      title: lesson['title'] as String? ?? quest.title,
      introduction: lesson['intro'] as String? ?? '',
      sections: <LearningSection>[
        LearningSection(
          heading: 'Spiegazione',
          body: lesson['core_explanation'] as String? ?? '',
        ),
        if (formula != null && formula.trim().isNotEmpty)
          LearningSection(heading: 'Formula', body: formula),
        LearningSection(
          heading: 'Esempio',
          body: lesson['example'] as String? ?? '',
        ),
        LearningSection(
          heading: 'Sintesi',
          body: lesson['summary'] as String? ?? '',
        ),
      ],
      keyIdeas: keyConcepts,
      comprehensionQuestion:
          lesson['reflection_question'] as String? ?? 'Che cosa hai compreso?',
      expectedConcepts: keyConcepts,
      shortSummary: lesson['summary'] as String? ?? '',
    );
  }

  String _pathIdForNode(Map<String, dynamic> node) {
    final pathId = node['path_id'] as String?;
    if (_pathIdMap.containsKey(pathId)) {
      return _pathIdMap[pathId]!;
    }
    final subjectId = node['subject_id'] as String?;
    if (_pathIdMap.containsKey(subjectId)) {
      return _pathIdMap[subjectId]!;
    }
    final tags = _stringList(node['tags']);
    for (final tag in tags) {
      final mapped = _pathIdMap[tag];
      if (mapped != null) {
        return mapped;
      }
    }
    return 'knowledge';
  }

  String _difficultyLabel(int difficulty) {
    if (difficulty >= 5) {
      return 'hard';
    }
    if (difficulty >= 3) {
      return 'medium';
    }
    return 'easy';
  }

  int _intValue(Object? value, {required int fallback}) {
    return value is num ? value.toInt() : fallback;
  }

  String _rewardTypeForPath(String pathId) {
    return switch (pathId) {
      'world' => 'shen',
      'self' => 'essenza',
      _ => 'xp',
    };
  }

  List<String> _stringList(Object? value) {
    return (value as List<dynamic>? ?? <dynamic>[]).whereType<String>().toList(
      growable: false,
    );
  }
}
