import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressPersistenceService {
  static const String _keyCoins = 'lugat_coins';
  static const String _keyGems = 'lugat_gems';
  static const String _keyKP = 'lugat_kp';
  static const String _keyCompletedLevelIds = 'lugat_completed_level_ids';
  static const String _keySolvedWordsMap = 'lugat_solved_words_map';

  static Future<void> saveProgress({
    required int coins,
    required int gems,
    required int kp,
    required Set<int> completedLevelIds,
    required Map<int, Set<int>> solvedWordsPerLevel,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCoins, coins);
    await prefs.setInt(_keyGems, gems);
    await prefs.setInt(_keyKP, kp);

    final completedList = completedLevelIds.toList();
    await prefs.setString(_keyCompletedLevelIds, json.encode(completedList));

    final Map<String, List<int>> serializableMap = {};
    solvedWordsPerLevel.forEach((levelId, wordSet) {
      serializableMap[levelId.toString()] = wordSet.toList();
    });
    await prefs.setString(_keySolvedWordsMap, json.encode(serializableMap));
  }

  static Future<Map<String, dynamic>> loadProgress() async {
    final prefs = await SharedPreferences.getInstance();

    final coins = prefs.getInt(_keyCoins);
    final gems = prefs.getInt(_keyGems);
    final kp = prefs.getInt(_keyKP);

    Set<int>? completedLevelIds;
    final completedRaw = prefs.getString(_keyCompletedLevelIds);
    if (completedRaw != null) {
      try {
        final List<dynamic> decoded = json.decode(completedRaw);
        completedLevelIds = decoded.map((e) => e as int).toSet();
      } catch (_) {}
    }

    Map<int, Set<int>>? solvedWordsPerLevel;
    final solvedRaw = prefs.getString(_keySolvedWordsMap);
    if (solvedRaw != null) {
      try {
        final Map<String, dynamic> decoded = json.decode(solvedRaw);
        solvedWordsPerLevel = {};
        decoded.forEach((key, value) {
          final int levelId = int.parse(key);
          final Set<int> wordSet = (value as List<dynamic>).map((e) => e as int).toSet();
          solvedWordsPerLevel![levelId] = wordSet;
        });
      } catch (_) {}
    }

    return {
      'coins': coins,
      'gems': gems,
      'kp': kp,
      'completedLevelIds': completedLevelIds,
      'solvedWordsPerLevel': solvedWordsPerLevel,
    };
  }
}
