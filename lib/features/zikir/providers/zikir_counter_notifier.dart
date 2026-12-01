import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/celebration_service.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../dashboard/providers/share_reminder_provider.dart';
import '../../gamification/providers/gamification_providers.dart';
import 'zikir_log_helper.dart';
import 'zikir_selection_providers.dart';

/// Zikir Counter State Controller state snapshot.
class ZikirCounterState {
  final int currentCount;
  final int target;
  final int lap;
  final int totalCount;

  ZikirCounterState({
    required this.currentCount,
    required this.target,
    required this.lap,
    required this.totalCount,
  });

  double get progress =>
      target > 0 ? (currentCount / target).clamp(0.0, 1.0) : 0.0;

  ZikirCounterState copyWith({
    int? currentCount,
    int? target,
    int? lap,
    int? totalCount,
  }) {
    return ZikirCounterState(
      currentCount: currentCount ?? this.currentCount,
      target: target ?? this.target,
      lap: lap ?? this.lap,
      totalCount: totalCount ?? this.totalCount,
    );
  }
}

class ZikirCounterNotifier extends StateNotifier<ZikirCounterState> {
  final Ref ref;
  final AppDatabase db;
  final Zikir zikir;

  static const List<Map<String, String>> birdList =
      ZikirCounterLogHelper.birdList;

  Timer? _debounceTimer;
  int _pendingCount = 0;
  bool _hasSelectionSaved = false;

  ZikirCounterNotifier(this.ref, this.db, this.zikir)
      : super(ZikirCounterState(
          currentCount: zikir.currentCount,
          target: zikir.target,
          lap: zikir.lap,
          totalCount: zikir.totalCount,
        ));

  void increment({
    bool isInfinite = false,
    bool isSoundEnabled = true,
    bool isVibrationEnabled = true,
  }) {
    final nextCount = state.currentCount + 1;
    final nextTotal = state.totalCount + 1;
    _pendingCount++;

    if (!_hasSelectionSaved) {
      _hasSelectionSaved = true;
      try {
        ref.read(selectedZikirIdProvider.notifier).select(zikir.id);
      } catch (e) {
        debugPrint('[ZikirCounterNotifier] select active zikir error: $e');
      }
    }

    if (isVibrationEnabled) HapticService.countTap();

    if (!isInfinite && nextCount >= state.target && state.target > 0) {
      _completeStandardTarget(
        nextTotal: nextTotal,
        isSoundEnabled: isSoundEnabled,
        isVibrationEnabled: isVibrationEnabled,
      );
      return;
    }

    _advanceActiveCount(
      nextCount: nextCount,
      nextTotal: nextTotal,
      isInfinite: isInfinite,
      isSoundEnabled: isSoundEnabled,
      isVibrationEnabled: isVibrationEnabled,
    );
  }

  void _completeStandardTarget({
    required int nextTotal,
    required bool isSoundEnabled,
    required bool isVibrationEnabled,
  }) {
    final nextLap = state.lap + 1;
    state = state.copyWith(currentCount: 0, lap: nextLap, totalCount: nextTotal);
    _triggerCelebrationAndShare(
      subtitle: '${zikir.name} tamamlandı',
      reminderCount: state.target,
      isSoundEnabled: isSoundEnabled,
      isVibrationEnabled: isVibrationEnabled,
    );
    _flushPending(0, nextLap, nextTotal);
    _triggerCloudSync(const Duration(seconds: 1));
  }

  void _advanceActiveCount({
    required int nextCount,
    required int nextTotal,
    required bool isInfinite,
    required bool isSoundEnabled,
    required bool isVibrationEnabled,
  }) {
    final nextLap = (isInfinite && state.target > 0)
        ? (nextCount ~/ state.target)
        : state.lap;
    final isInfiniteLapCompleted = isInfinite &&
        state.target > 0 &&
        nextCount > 0 &&
        (nextCount % state.target == 0);

    if (isInfiniteLapCompleted) {
      _triggerCelebrationAndShare(
        subtitle: '${zikir.name} (${state.target} zikir) tamamlandı',
        reminderCount: nextCount,
        isSoundEnabled: isSoundEnabled,
        isVibrationEnabled: isVibrationEnabled,
      );
    }

    state = state.copyWith(
      currentCount: nextCount,
      lap: nextLap,
      totalCount: nextTotal,
    );

    if (_pendingCount >= 25) {
      _flushPending(nextCount, nextLap, nextTotal);
    } else {
      _scheduleDebouncedCommit(nextCount, nextLap, nextTotal);
    }
  }

  void _triggerCelebrationAndShare({
    required String subtitle,
    required int reminderCount,
    required bool isSoundEnabled,
    required bool isVibrationEnabled,
  }) {
    if (isVibrationEnabled) HapticService.targetReached();
    if (isSoundEnabled) SoundPoolService.playChirp(type: zikir.soundEffect);
    final randomBird = ZikirCounterLogHelper.pickRandomBird();
    try {
      ref.read(celebrationProvider.notifier).trigger(
        CelebrationEvent(
          type: CelebrationType.zikirTarget,
          title: 'Elhamdülillah 🌟',
          subtitle: subtitle,
          hadithOrVirtue: randomBird['desc']!,
          xpGained: 50,
        ),
      );
      ref.read(gamificationNotifierProvider).addGold(50);
    } catch (e) {
      debugPrint('[ZikirCounterNotifier] celebration trigger error: $e');
    }

    try {
      ref.read(shareReminderProvider.notifier).setReminder(
        title: zikir.name,
        subtitle: '$reminderCount zikir',
        type: ShareReminderType.zikir,
        metadata: {
          'name': zikir.name,
          'target': state.target,
          'count': reminderCount,
          'arabic': zikir.arabic,
        },
      );
    } catch (e) {
      debugPrint('[ZikirCounterNotifier] shareReminder error: $e');
    }
  }

  void _scheduleDebouncedCommit(int count, int lap, int total) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1000), () {
      _flushPending(count, lap, total);
    });
  }

  Future<void> flushPending() async {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    if (_pendingCount > 0) {
      await _flushPending(state.currentCount, state.lap, state.totalCount);
    }
  }

  Future<void> onExitInfiniteMode() async {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    final countToLog = _pendingCount;
    _pendingCount = 0;
    final finalTotal = state.totalCount;
    state = state.copyWith(currentCount: 0);

    await _commitToDb(0, state.lap, finalTotal);
    if (countToLog > 0) await _logZikir(countToLog);
    _triggerCloudSync(const Duration(seconds: 1));
  }

  Future<void> _flushPending(int count, int lap, int total) async {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    final countToLog = _pendingCount;
    _pendingCount = 0;

    await _commitToDb(count, lap, total);
    if (countToLog > 0) await _logZikir(countToLog);
    _triggerCloudSync(const Duration(seconds: 3));
  }

  void syncExternalUpdate({
    int? currentCount,
    int? target,
    int? lap,
    int? totalCount,
  }) {
    state = state.copyWith(
      currentCount: currentCount,
      target: target,
      lap: lap,
      totalCount: totalCount,
    );
  }

  void reset() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _pendingCount = 0;
    HapticService.selectionClick();
    state = state.copyWith(currentCount: 0, lap: 0);
    _commitToDb(0, 0, state.totalCount);
    _triggerCloudSync(const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    if (_pendingCount > 0) {
      final countToLog = _pendingCount;
      _pendingCount = 0;
      _commitToDb(state.currentCount, state.lap, state.totalCount);
      _logZikir(countToLog);
      _triggerCloudSync(const Duration(seconds: 1));
    }
    super.dispose();
  }

  void _triggerCloudSync(Duration delay) {
    try {
      CloudSyncEngine.instance.triggerDebouncedSync(ref, delay: delay);
    } catch (e) {
      debugPrint('[ZikirCounterNotifier] cloud sync trigger error: $e');
    }
  }

  Future<void> _commitToDb(int count, int lap, int total) async {
    try {
      await (db.update(db.zikirs)..where((t) => t.id.equals(zikir.id))).write(
        ZikirsCompanion(
          currentCount: Value(count),
          lap: Value(lap),
          totalCount: Value(total),
          lastPracticed: Value(DateTime.now()),
        ),
      );
    } catch (e) {
      debugPrint('[ZikirCounterNotifier] _commitToDb error: $e');
    }
  }

  Future<void> _logZikir(int count) => ZikirCounterLogHelper.logAndCheckGoal(
        ref: ref,
        db: db,
        zikirId: zikir.id,
        count: count,
      );
}

final zikirCounterNotifierProvider = StateNotifierProvider.autoDispose
    .family<ZikirCounterNotifier, ZikirCounterState, int>((ref, zikirId) {
  final db = ref.watch(databaseProvider);
  final zikirs = ref.read(zikirListStreamProvider).valueOrNull ?? [];
  final zikir = zikirs.where((z) => z.id == zikirId).firstOrNull ??
      Zikir(
        id: zikirId,
        name: 'Zikir',
        target: 33,
        currentCount: 0,
        totalCount: 0,
        lap: 0,
        isFavorite: false,
        category: 'genel',
        soundEffect: 'bulbul',
        vibrationEnabled: true,
        createdAt: DateTime.now(),
      );
  return ZikirCounterNotifier(ref, db, zikir);
});
