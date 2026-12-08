import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/core_providers.dart';

/// Persistent bidirectional time economy linking the Runner lobby and Medrese sessions:
/// - Coins collected during a run grant ONLY [sessionBonusTimeSeconds] (not Akçe).
/// - Words & stars earned inside a Medrese session replenish [runTimeBankSeconds].
@immutable
class RunnerEconomyState {
  const RunnerEconomyState({
    this.runTimeBankSeconds = defaultInitialRunSeconds,
    this.sessionBonusTimeSeconds = 0,
    this.totalRunMeters = 0,
    this.bestRunMeters = 0,
    this.lastGainedRunSeconds = 0,
  });

  factory RunnerEconomyState.fromJson(Map<String, dynamic> json) {
    return RunnerEconomyState(
      runTimeBankSeconds:
          ((json['runTimeBankSeconds'] as num?)?.toInt() ?? defaultInitialRunSeconds)
              .clamp(0, maxRunTimeBankSeconds),
      sessionBonusTimeSeconds:
          ((json['sessionBonusTimeSeconds'] as num?)?.toInt() ?? 0)
              .clamp(0, maxSessionBonusSeconds),
      totalRunMeters: math.max(0, (json['totalRunMeters'] as num?)?.toInt() ?? 0),
      bestRunMeters: math.max(0, (json['bestRunMeters'] as num?)?.toInt() ?? 0),
      lastGainedRunSeconds:
          math.max(0, (json['lastGainedRunSeconds'] as num?)?.toInt() ?? 0),
    );
  }

  static const int defaultInitialRunSeconds = 30;
  static const int minEmergencyRunSeconds = 15;
  static const int maxRunTimeBankSeconds = 120;
  static const int maxSessionBonusSeconds = 180;
  static const int metersPerMenzil = 400;

  final int runTimeBankSeconds;
  final int sessionBonusTimeSeconds;
  final int totalRunMeters;
  final int bestRunMeters;
  final int lastGainedRunSeconds;

  int get currentMenzilIndex => (totalRunMeters ~/ metersPerMenzil).clamp(0, 22);

  /// Prevents soft-locking when banked run time runs out: always provides an
  /// emergency breath of [minEmergencyRunSeconds] to escape toward a Medrese.
  int get effectiveNextRunSeconds =>
      runTimeBankSeconds >= minEmergencyRunSeconds
          ? runTimeBankSeconds
          : minEmergencyRunSeconds;

  Map<String, dynamic> toJson() => {
        'runTimeBankSeconds': runTimeBankSeconds,
        'sessionBonusTimeSeconds': sessionBonusTimeSeconds,
        'totalRunMeters': totalRunMeters,
        'bestRunMeters': bestRunMeters,
        'lastGainedRunSeconds': lastGainedRunSeconds,
      };

  RunnerEconomyState copyWith({
    int? runTimeBankSeconds,
    int? sessionBonusTimeSeconds,
    int? totalRunMeters,
    int? bestRunMeters,
    int? lastGainedRunSeconds,
  }) {
    return RunnerEconomyState(
      runTimeBankSeconds: runTimeBankSeconds ?? this.runTimeBankSeconds,
      sessionBonusTimeSeconds:
          sessionBonusTimeSeconds ?? this.sessionBonusTimeSeconds,
      totalRunMeters: totalRunMeters ?? this.totalRunMeters,
      bestRunMeters: bestRunMeters ?? this.bestRunMeters,
      lastGainedRunSeconds: lastGainedRunSeconds ?? this.lastGainedRunSeconds,
    );
  }
}

final runnerEconomyControllerProvider =
    StateNotifierProvider<RunnerEconomyController, RunnerEconomyState>((ref) {
  return RunnerEconomyController(ref.watch(sharedPreferencesProvider));
});

class RunnerEconomyController extends StateNotifier<RunnerEconomyState> {
  RunnerEconomyController(this._prefs) : super(_load(_prefs));

  static const String storageKey = 'cuhela_runner_economy_v1';
  final SharedPreferences _prefs;

  static RunnerEconomyState _load(SharedPreferences prefs) {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const RunnerEconomyState();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return RunnerEconomyState.fromJson(decoded);
      }
    } catch (_) {}
    return const RunnerEconomyState();
  }

  Future<void> _persist() async {
    try {
      await _prefs.setString(storageKey, jsonEncode(state.toJson()));
    } catch (_) {}
  }

  /// Records a completed or interrupted escape run. Each collected gold coin
  /// adds +1 second strictly to [RunnerEconomyState.sessionBonusTimeSeconds]
  /// (capped at [RunnerEconomyState.maxSessionBonusSeconds]).
  Future<int> recordRunResult({
    required int distanceMeters,
    required int coinsCollected,
    required int remainingRunSeconds,
  }) async {
    final safeMeters = math.max<int>(0, distanceMeters);
    final prevBonus = state.sessionBonusTimeSeconds;
    final int nextBonus = (prevBonus + math.max<int>(0, coinsCollected))
        .clamp(0, RunnerEconomyState.maxSessionBonusSeconds);
    final int deltaBonus = nextBonus - prevBonus;

    state = state.copyWith(
      runTimeBankSeconds:
          remainingRunSeconds.clamp(0, RunnerEconomyState.maxRunTimeBankSeconds),
      sessionBonusTimeSeconds: nextBonus,
      totalRunMeters: state.totalRunMeters + safeMeters,
      bestRunMeters: math.max(state.bestRunMeters, safeMeters),
    );
    await _persist();
    return deltaBonus;
  }

  /// Consumes and resets banked session bonus time when starting a Medrese session.
  Future<int> consumeSessionBonusSeconds() async {
    final bonus = state.sessionBonusTimeSeconds;
    if (bonus <= 0) return 0;
    state = state.copyWith(sessionBonusTimeSeconds: 0);
    await _persist();
    return bonus;
  }

  /// Grants new runner fuel seconds earned from solving words in a Medrese session.
  Future<int> grantRunTimeFromSession({
    required int foundWords,
    required int correctGuesses,
    required int stars,
    required int bestCombo,
  }) async {
    final gained =
        (foundWords * 2 + correctGuesses * 2 + stars * 4 + bestCombo)
            .clamp(10, 45);
    final nextBank = (state.runTimeBankSeconds + gained)
        .clamp(0, RunnerEconomyState.maxRunTimeBankSeconds);
    state = state.copyWith(
      runTimeBankSeconds: nextBank,
      lastGainedRunSeconds: gained,
    );
    await _persist();
    return gained;
  }
}
