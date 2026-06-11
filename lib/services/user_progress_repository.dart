import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_quest.dart';

class UserProgressRepository {
  static const String _completedQuestIdsKey =
      'via_immortale_completed_quest_ids_v1';
  static const String _masteryScoresKey = 'via_immortale_mastery_scores_v1';
  static const String _dailyQuestPrefix = 'via_immortale_daily_quests_v1_';

  Future<Set<String>> loadCompletedQuestIds() async {
    final preferences = await SharedPreferences.getInstance();
    return (preferences.getStringList(_completedQuestIdsKey) ?? <String>[])
        .toSet();
  }

  Future<void> saveCompletedQuest(String questId) async {
    final preferences = await SharedPreferences.getInstance();
    final ids =
        (preferences.getStringList(_completedQuestIdsKey) ?? <String>[]).toSet()
          ..add(questId);
    await preferences.setStringList(_completedQuestIdsKey, ids.toList());
  }

  Future<void> saveCompletedNode(String nodeId) async {
    final preferences = await SharedPreferences.getInstance();
    final scores = await _loadMasteryScores(preferences);
    scores[nodeId] = 1;
    await preferences.setString(_masteryScoresKey, jsonEncode(scores));
  }

  Future<double> getMasteryScore(String nodeId) async {
    final preferences = await SharedPreferences.getInstance();
    final scores = await _loadMasteryScores(preferences);
    return (scores[nodeId] as num?)?.toDouble() ?? 0;
  }

  Future<void> saveDailyQuests(
    DateTime date,
    List<LearningQuest> quests,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final payload = quests.map((quest) => quest.toJson()).toList();
    await preferences.setString(_dailyQuestKey(date), jsonEncode(payload));
  }

  Future<List<LearningQuest>> loadDailyQuests(DateTime date) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_dailyQuestKey(date));
    if (raw == null) {
      return <LearningQuest>[];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(LearningQuest.fromJson)
          .toList(growable: false);
    } on Object {
      return <LearningQuest>[];
    }
  }

  String _dailyQuestKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$_dailyQuestPrefix${date.year}$month$day';
  }

  Future<Map<String, dynamic>> _loadMasteryScores(
    SharedPreferences preferences,
  ) async {
    final raw = preferences.getString(_masteryScoresKey);
    if (raw == null) {
      return <String, dynamic>{};
    }
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on Object {
      return <String, dynamic>{};
    }
  }
}
