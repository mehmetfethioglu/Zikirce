import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/session/user_session.dart';
import '../domain/home_quick_card_id.dart';

/// Persistence contract for the user's selected home quick-access cards.
abstract interface class HomeQuickCardsRepository {
  Future<List<HomeQuickCardId>> loadSelectedCards(String sessionId);

  Future<void> saveSelectedCards(
    String sessionId,
    List<HomeQuickCardId> cards,
  );
}

/// SharedPreferences-backed per-session store for home quick-access cards.
class SharedPrefsHomeQuickCardsRepository implements HomeQuickCardsRepository {
  const SharedPrefsHomeQuickCardsRepository();

  static const String _baseKey = 'home_quick_cards_v1';

  static String storageKeyForSession(String sessionId) {
    if (sessionId.isEmpty || sessionId == UserSession.defaultSessionId) {
      return _baseKey;
    }
    return '${_baseKey}_$sessionId';
  }

  @override
  Future<List<HomeQuickCardId>> loadSelectedCards(String sessionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawKeys = prefs.getStringList(storageKeyForSession(sessionId));
      return HomeQuickCardId.sanitizeSelection(rawKeys);
    } catch (e) {
      debugPrint('[HomeQuickCardsRepository] loadSelectedCards failed: $e');
      return List<HomeQuickCardId>.from(HomeQuickCardId.defaultOrder);
    }
  }

  @override
  Future<void> saveSelectedCards(
    String sessionId,
    List<HomeQuickCardId> cards,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sanitized = cards.isEmpty
          ? HomeQuickCardId.defaultOrder
          : cards;
      await prefs.setStringList(
        storageKeyForSession(sessionId),
        sanitized.map((c) => c.storageKey).toList(growable: false),
      );
    } catch (e) {
      debugPrint('[HomeQuickCardsRepository] saveSelectedCards failed: $e');
    }
  }
}
