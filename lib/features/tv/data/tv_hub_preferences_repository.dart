import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Zikirce TV hub bağımsız Mushaf sayfa ilerlemesi ve oturum Drive e-posta I/O katmanı.
class TvHubPreferencesRepository {
  const TvHubPreferencesRepository();

  static const String mushafLastPageKey = 'mushaf_independent_last_page';

  Future<int?> loadIndependentMushafPage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPage = prefs.getInt(mushafLastPageKey);
      if (savedPage != null && savedPage >= 1 && savedPage <= 605) {
        return savedPage;
      }
    } catch (e) {
      debugPrint('[TvHubPreferencesRepository] load mushaf page notice: $e');
    }
    return null;
  }

  Future<void> saveIndependentMushafPage(int page) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(mushafLastPageKey, page);
    } catch (e) {
      debugPrint('[TvHubPreferencesRepository] save mushaf page notice: $e');
    }
  }

  Future<String?> loadSessionGoogleEmail(
    String sessionId, {
    required bool isDefaultSession,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('GoogleDrive_UserEmail_$sessionId') ??
          (isDefaultSession ? prefs.getString('GoogleDrive_UserEmail') : null);
    } catch (e) {
      debugPrint('[TvHubPreferencesRepository] load session email notice: $e');
      return null;
    }
  }
}
