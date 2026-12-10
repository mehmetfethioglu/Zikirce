import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/hifz_refik_models.dart';

/// Session-scoped persistence & bounded pure state mutations for Refik Circle.
class HifzRefikRepository {
  static const int _maxArzHistory = 100;

  const HifzRefikRepository();

  static String storageKey(String sessionId) => 'Hifz_RefikCircle_$sessionId';

  Future<HifzRefikState> load(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey(sessionId));
    if (raw == null || raw.isEmpty) return const HifzRefikState();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HifzRefikState.fromJson(decoded);
      }
      if (decoded is Map) {
        return HifzRefikState.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Fallback to clean state if stored JSON was corrupted.
    }
    return const HifzRefikState();
  }

  Future<void> save(String sessionId, HifzRefikState state) async {
    final prefs = await SharedPreferences.getInstance();
    final bounded = state.copyWith(
      arzHistory: state.arzHistory.take(_maxArzHistory).toList(),
    );
    await prefs.setString(storageKey(sessionId), jsonEncode(bounded.toJson()));
  }

  /// Inserts or updates a member matched by [HifzRefikMember.id].
  static HifzRefikState upsertMember(HifzRefikState current, HifzRefikMember member) {
    final updated = List<HifzRefikMember>.from(current.members);
    final idx = updated.indexWhere((m) => m.id == member.id);
    if (idx >= 0) {
      updated[idx] = member;
    } else {
      updated.insert(0, member);
    }
    return current.copyWith(members: updated);
  }

  /// Removes a companion by [memberId].
  static HifzRefikState removeMember(HifzRefikState current, String memberId) {
    return current.copyWith(
      members: current.members.where((m) => m.id != memberId).toList(),
    );
  }

  /// Prepends a new Arz session and trims history to [_maxArzHistory].
  static HifzRefikState addArzSession(HifzRefikState current, HifzArzSession session) {
    final list = [session, ...current.arzHistory];
    return current.copyWith(
      arzHistory: list.take(_maxArzHistory).toList(),
    );
  }

  /// Updates an existing Arz session status and optional reviewer note.
  static HifzRefikState updateArzStatus(
    HifzRefikState current, {
    required String arzId,
    required HifzArzStatus status,
    String? note,
  }) {
    final updated = current.arzHistory.map((item) {
      if (item.id != arzId) return item;
      return item.copyWith(
        status: status,
        note: note ?? item.note,
      );
    }).toList();
    return current.copyWith(arzHistory: updated);
  }
}
