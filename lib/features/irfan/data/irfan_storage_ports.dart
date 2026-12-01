import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/irfan_models.dart';
import 'irfan_question_bank.dart';

/// Storage abstraction (DIP) decoupling domain persistence from concrete SharedPreferences.
abstract interface class IrfanStoragePort {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<int?> getInt(String key);
  Future<void> setInt(String key, int value);
  Future<bool?> getBool(String key);
  Future<void> setBool(String key, bool value);
}

/// Concrete SharedPreferences adapter implementing [IrfanStoragePort].
class SharedPrefsIrfanStorage implements IrfanStoragePort {
  Future<SharedPreferences>? _prefsFuture;

  Future<SharedPreferences> _prefs() =>
      _prefsFuture ??= SharedPreferences.getInstance();

  @override
  Future<String?> getString(String key) async => (await _prefs()).getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await (await _prefs()).setString(key, value);
  }

  @override
  Future<int?> getInt(String key) async => (await _prefs()).getInt(key);

  @override
  Future<void> setInt(String key, int value) async {
    await (await _prefs()).setInt(key, value);
  }

  @override
  Future<bool?> getBool(String key) async => (await _prefs()).getBool(key);

  @override
  Future<void> setBool(String key, bool value) async {
    await (await _prefs()).setBool(key, value);
  }
}

/// Question corpus port (DIP) enabling deterministic testing and clean layering.
abstract interface class IrfanQuestionSource {
  List<IrfanQuestion> get allQuestions;
  IrfanQuestion? byId(String id);
  List<IrfanQuestion> byNode(IrfanTopic topic, IrfanTier tier);
  List<IrfanQuestion> byFarzId(int farzId);
  List<IrfanQuestion> byThemeTags(Set<String> tags);
}

/// Default corpus adapter backed by [IrfanQuestionBank].
class DefaultIrfanQuestionSource implements IrfanQuestionSource {
  const DefaultIrfanQuestionSource();

  @override
  List<IrfanQuestion> get allQuestions => IrfanQuestionBank.allQuestions;

  @override
  IrfanQuestion? byId(String id) => IrfanQuestionBank.byId(id);

  @override
  List<IrfanQuestion> byNode(IrfanTopic topic, IrfanTier tier) =>
      IrfanQuestionBank.byNode(topic, tier);

  @override
  List<IrfanQuestion> byFarzId(int farzId) => IrfanQuestionBank.byFarzId(farzId);

  @override
  List<IrfanQuestion> byThemeTags(Set<String> tags) =>
      IrfanQuestionBank.byThemeTags(tags);
}

/// Result returned when recording a single question attempt.
@immutable
class IrfanAnswerOutcome {
  final Set<String> newlyEligibleBadgeIds;

  const IrfanAnswerOutcome({
    this.newlyEligibleBadgeIds = const {},
  });
}

/// Result returned when completing the Daily 5 session.
@immutable
class IrfanDailyCompletionOutcome {
  final bool bonusAwardedNow;
  final int updatedStreakDays;
  final Set<String> newlyEligibleBadgeIds;

  const IrfanDailyCompletionOutcome({
    required this.bonusAwardedNow,
    required this.updatedStreakDays,
    this.newlyEligibleBadgeIds = const {},
  });
}
