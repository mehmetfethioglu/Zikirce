import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FiqhLibraryRepository {
  static const String completedFarzPrefKey = 'CompletedFarzIds_v1';

  const FiqhLibraryRepository._();

  static Future<Set<int>> loadCompletedFarzIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedList = prefs.getStringList(completedFarzPrefKey) ?? const [];
      return savedList.map(int.tryParse).whereType<int>().toSet();
    } catch (e) {
      debugPrint('[FiqhLibraryRepository] Load read status error: $e');
      return <int>{};
    }
  }

  static Future<void> saveCompletedFarzIds(Set<int> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        completedFarzPrefKey,
        ids.map((id) => id.toString()).toList(),
      );
    } catch (e) {
      debugPrint('[FiqhLibraryRepository] Save read status error: $e');
    }
  }
}
