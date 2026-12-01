import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/utils/pref_utils.dart';

/// Stream of all dhikrs from DB.
final zikirListStreamProvider = StreamProvider<List<Zikir>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.zikirs)
        ..orderBy([
          (t) => OrderingTerm(expression: t.isFavorite, mode: OrderingMode.desc),
          (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
        ]))
      .watch();
});

/// Currently selected Zikir in the counter with session-aware persistent storage.
class SelectedZikirIdNotifier extends StateNotifier<int?> {
  final Ref? ref;

  SelectedZikirIdNotifier([this.ref]) : super(null) {
    _load();
  }

  String _getPrefKey([String? customSessionId]) {
    final sid = customSessionId ??
        (ref != null
            ? ref!.read(activeSessionProvider).id
            : UserSession.defaultSessionId);
    return sid != UserSession.defaultSessionId
        ? 'LastSelectedZikirId_$sid'
        : 'LastSelectedZikirId';
  }

  String get _prefKey => _getPrefKey();

  Future<void> reloadForSession([String? targetSessionId]) async {
    await _load(targetSessionId);
  }

  Future<void> _load([String? targetSessionId]) async {
    try {
      final sid = targetSessionId ??
          (ref != null
              ? ref!.read(activeSessionProvider).id
              : UserSession.defaultSessionId);
      final prefs = await SharedPreferences.getInstance();
      final id = PrefUtils.getIntOrNull(prefs, _getPrefKey(sid)) ??
          (sid == UserSession.defaultSessionId
              ? PrefUtils.getIntOrNull(prefs, 'LastSelectedZikirId')
              : null);
      state = id;
    } catch (e) {
      debugPrint('[SelectedZikirIdNotifier] _load error: $e');
    }
  }

  Future<void> select(int id) async {
    state = id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefKey, id);
      final isDefault = ref != null
          ? ref!.read(activeSessionProvider).id == UserSession.defaultSessionId
          : true;
      if (isDefault) await prefs.setInt('LastSelectedZikirId', id);
    } catch (e) {
      debugPrint('[SelectedZikirIdNotifier] select error: $e');
    }
  }

  @override
  set state(int? value) {
    super.state = value;
    if (value != null) {
      SharedPreferences.getInstance().then((prefs) {
        prefs.setInt(_prefKey, value);
        final isDefault = ref != null
            ? ref!.read(activeSessionProvider).id == UserSession.defaultSessionId
            : true;
        if (isDefault) prefs.setInt('LastSelectedZikirId', value);
      }).catchError((Object e) {
        debugPrint('[SelectedZikirIdNotifier] persist error: $e');
      });
    }
  }
}

final selectedZikirIdProvider =
    StateNotifierProvider<SelectedZikirIdNotifier, int?>((ref) {
  return SelectedZikirIdNotifier(ref);
});

final currentZikirProvider = Provider<Zikir?>((ref) {
  final zikirsAsync = ref.watch(zikirListStreamProvider);
  final selectedId = ref.watch(selectedZikirIdProvider);

  return zikirsAsync.when(
    data: (list) {
      if (list.isEmpty) return null;
      if (selectedId != null) {
        final match = list.where((z) => z.id == selectedId).firstOrNull;
        if (match != null) return match;
      }
      final practiced = list.where((z) => z.lastPracticed != null).toList();
      if (practiced.isNotEmpty) {
        practiced.sort((a, b) => b.lastPracticed!.compareTo(a.lastPracticed!));
        return practiced.first;
      }
      return list.first;
    },
    loading: () => null,
    error: (_, __) => null,
  );
});
