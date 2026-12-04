import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'telemetry_service.dart';

/// Mutlu anlarda uygulama içi mağaza puanlama istemi sözleşmesi.
abstract interface class ReviewPromptService {
  Future<bool> maybeRequestReview({
    required int sessionsCompleted,
    required int streakDays,
    required int earnedStars,
  });
}

class NoopReviewPromptService implements ReviewPromptService {
  const NoopReviewPromptService();

  @override
  Future<bool> maybeRequestReview({
    required int sessionsCompleted,
    required int streakDays,
    required int earnedStars,
  }) async =>
      false;
}

class StoreReviewPromptService implements ReviewPromptService {
  StoreReviewPromptService({
    required SharedPreferences sharedPreferences,
    this.telemetry = const NoopTelemetryService(),
    Future<bool> Function()? requestReviewFn,
    int Function()? nowMsResolver,
  })  : _prefs = sharedPreferences,
        _requestReviewFn = requestReviewFn ?? _defaultStoreReviewCall,
        _nowMsResolver =
            nowMsResolver ?? (() => DateTime.now().millisecondsSinceEpoch);

  static const String lastPromptMsKey = 'cuhela_review_last_ms';
  static const String promptCountKey = 'cuhela_review_count';
  static const int maxLifetimePrompts = 3;
  static const int cooldownMs = 90 * 24 * 60 * 60 * 1000;

  final SharedPreferences _prefs;
  final TelemetryService telemetry;
  final Future<bool> Function() _requestReviewFn;
  final int Function() _nowMsResolver;

  static Future<bool> _defaultStoreReviewCall() async {
    if (kIsWeb) return false;
    final inAppReview = InAppReview.instance;
    if (!await inAppReview.isAvailable()) return false;
    await inAppReview.requestReview();
    return true;
  }

  @override
  Future<bool> maybeRequestReview({
    required int sessionsCompleted,
    required int streakDays,
    required int earnedStars,
  }) async {
    final eligibleMoment =
        (sessionsCompleted >= 3 && earnedStars == 3) || streakDays >= 3;
    if (!eligibleMoment) return false;

    final count = _prefs.getInt(promptCountKey) ?? 0;
    if (count >= maxLifetimePrompts) return false;

    final nowMs = _nowMsResolver();
    final lastMs = _prefs.getInt(lastPromptMsKey) ?? 0;
    if (lastMs > 0 && (nowMs - lastMs) < cooldownMs) return false;

    try {
      final triggered = await _requestReviewFn();
      if (!triggered) return false;
      await _prefs.setInt(lastPromptMsKey, nowMs);
      await _prefs.setInt(promptCountKey, count + 1);
      telemetry.track('review_prompt_requested', {
        'sessions': sessionsCompleted,
        'streak': streakDays,
        'stars': earnedStars,
      });
      return true;
    } catch (error) {
      debugPrint('In-app review prompt skipped: $error');
      return false;
    }
  }
}
