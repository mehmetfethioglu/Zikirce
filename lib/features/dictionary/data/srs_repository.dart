import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/srs_engine.dart';

class SrsRepository {
  SrsRepository(this._prefs);

  static const String storageKey = 'cuhela_srs_cards_v1';

  final SharedPreferences _prefs;

  Map<String, SrsCardState> loadCards() {
    final raw = _prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const {};
      final out = <String, SrsCardState>{};
      for (final entry in decoded.entries) {
        final val = entry.value;
        if (val is Map<String, dynamic>) {
          out[entry.key] = SrsCardState.fromJson(entry.key, val);
        }
      }
      return out;
    } on FormatException catch (error) {
      debugPrint('Ignored corrupt SRS cache: $error');
      return const {};
    }
  }

  Future<void> saveCards(Map<String, SrsCardState> cards) async {
    final map = <String, dynamic>{
      for (final entry in cards.entries) entry.key: entry.value.toJson(),
    };
    await _prefs.setString(storageKey, jsonEncode(map));
  }

  Future<SrsCardState> recordAnswer(
    String wordKey, {
    required bool correct,
    int? nowMs,
  }) async {
    final cards = Map<String, SrsCardState>.from(loadCards());
    final current = cards[wordKey] ?? SrsCardState(wordKey: wordKey);
    final updated = SrsEngine.review(
      current,
      correct: correct,
      nowMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
    );
    cards[wordKey] = updated;
    await saveCards(cards);
    return updated;
  }

  Future<void> clearAll() async {
    await _prefs.remove(storageKey);
  }
}
