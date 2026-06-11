import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_state.dart';

abstract interface class SaveService {
  Future<GameState?> load();
  Future<void> save(GameState state);
}

class SharedPreferencesSaveService implements SaveService {
  static const String _saveKey = 'via_immortale_save_v1';

  @override
  Future<GameState?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final rawSave = preferences.getString(_saveKey);
    if (rawSave == null) {
      return null;
    }
    try {
      return GameState.fromJson(jsonDecode(rawSave) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> save(GameState state) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_saveKey, jsonEncode(state.toJson()));
  }
}
