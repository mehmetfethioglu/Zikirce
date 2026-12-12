import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/kiler/domain/kiler_models.dart';
import '../../features/kiler/domain/kiler_service.dart';
import '../../features/recipes/data/sqlite_meal_module_repository.dart';
import '../../features/recipes/domain/recipe_recommendation_engine.dart';
import 'kilerce_notification_copy.dart';
import 'kilerce_notification_models.dart';
import 'kilerce_notification_prefs.dart';
import 'kilerce_reminder_planner.dart';

export 'kilerce_notification_copy.dart';
export 'kilerce_notification_models.dart';

/// Manages local morning meal-plan missing-ingredient alerts, freshness reminders,
/// Android notification permissions, and native email client handoff.
class KilerceNotificationService {
  static final KilerceNotificationService instance =
      KilerceNotificationService._internal();

  static const String channelName = 'com.akarworks.kilerce/notifications';
  static const String menuChannelId = 'kilerce_menu_alerts';
  static const String sktChannelId = 'kilerce_skt_alerts';
  static const int menuMissingNotificationId = 32220;
  static const int expiryNotificationId = 32216;
  static const int testNotificationId = 32299;

  static const String _prefMorningMenuEnabled =
      'kilerce_morning_menu_notifications_enabled_v1';
  static const String _prefMorningHour = 'kilerce_morning_notify_hour_v1';
  static const String _prefMorningMinute = 'kilerce_morning_notify_minute_v1';
  static const String _prefPermissionAskedOnce =
      'kilerce_notify_permission_asked_v1';
  static const String _prefMenuLastNotifiedDay =
      'kilerce_menu_last_notified_day_v1';

  static const int defaultMorningHour = 8;
  static const int defaultMorningMinute = 30;

  final MethodChannel _channel;
  final DateTime Function() _nowProvider;
  VoidCallback? _pantryListener;
  Timer? _pantrySyncDebounce;

  KilerceNotificationService._internal({
    MethodChannel? channel,
    DateTime Function()? nowProvider,
  })  : _channel = channel ?? const MethodChannel(channelName),
        _nowProvider = nowProvider ?? DateTime.now;

  @visibleForTesting
  factory KilerceNotificationService.forTesting({
    MethodChannel? channel,
    DateTime Function()? nowProvider,
  }) {
    return KilerceNotificationService._internal(
      channel: channel,
      nowProvider: nowProvider,
    );
  }

  /// Computes the next morning trigger window (`today` if before cutoff, else `tomorrow`).
  static MorningTriggerWindow computeNextMorningTrigger({
    required DateTime now,
    required int hour,
    required int minute,
  }) =>
      KilerceMenuPayloadBuilder.computeNextMorningTrigger(
        now: now,
        hour: hour,
        minute: minute,
      );

  /// Builds a morning reminder payload for planned uncooked recipes on [dateIso]
  /// that are missing non-staple pantry ingredients. Returns `null` when complete.
  static MenuMissingNotificationPayload? buildMenuMissingNotificationPayload({
    required String dateIso,
    required List<MealPlanEntry> entries,
    required Map<String, KilerRecipe> recipeById,
    required List<PantryItem> pantryItems,
  }) =>
      KilerceMenuPayloadBuilder.buildMenuMissingNotificationPayload(
        dateIso: dateIso,
        entries: entries,
        recipeById: recipeById,
        pantryItems: pantryItems,
      );

  Future<KilerceNotificationSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool morningEnabled =
          prefs.getBool(_prefMorningMenuEnabled) ?? true;
      final int hour =
          (prefs.getInt(_prefMorningHour) ?? defaultMorningHour).clamp(0, 23);
      final int minute =
          (prefs.getInt(_prefMorningMinute) ?? defaultMorningMinute)
              .clamp(0, 59);
      final bool sktEnabled = await KilerceNotificationPrefs.isSktEnabled();
      return KilerceNotificationSettings(
        morningMenuEnabled: morningEnabled,
        morningHour: hour,
        morningMinute: minute,
        sktEnabled: sktEnabled,
      );
    } catch (e) {
      debugPrint('KilerceNotificationService.loadSettings error: $e');
      return const KilerceNotificationSettings(
        morningMenuEnabled: true,
        morningHour: defaultMorningHour,
        morningMinute: defaultMorningMinute,
        sktEnabled: true,
      );
    }
  }

  Future<void> setMorningMenuEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefMorningMenuEnabled, enabled);
    } catch (e) {
      debugPrint('KilerceNotificationService.setMorningMenuEnabled error: $e');
    }
  }

  Future<void> setMorningTime(int hour, int minute) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefMorningHour, hour.clamp(0, 23));
      await prefs.setInt(_prefMorningMinute, minute.clamp(0, 59));
    } catch (e) {
      debugPrint('KilerceNotificationService.setMorningTime error: $e');
    }
  }

  Future<bool> areNotificationsEnabled() async {
    try {
      final bool? enabled =
          await _channel.invokeMethod<bool>('areNotificationsEnabled');
      return enabled ?? true;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint(
        'KilerceNotificationService.areNotificationsEnabled error: $e',
      );
      return false;
    } catch (e) {
      debugPrint(
        'KilerceNotificationService.areNotificationsEnabled error: $e',
      );
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      final bool? granted =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('KilerceNotificationService.requestPermission error: $e');
      return false;
    } catch (e) {
      debugPrint('KilerceNotificationService.requestPermission error: $e');
      return false;
    }
  }

  Future<bool> requestPermissionIfNeededOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool alreadyAsked =
          prefs.getBool(_prefPermissionAskedOnce) ?? false;
      if (alreadyAsked) {
        return await areNotificationsEnabled();
      }
      await prefs.setBool(_prefPermissionAskedOnce, true);
      return await requestPermission();
    } catch (e) {
      debugPrint(
        'KilerceNotificationService.requestPermissionIfNeededOnce error: $e',
      );
      return false;
    }
  }

  Future<bool> sendTestNotification() async {
    return _showNotification(
      id: testNotificationId,
      channelId: menuChannelId,
      title: KilerceNotificationCopy.testNotification.title,
      body: KilerceNotificationCopy.testNotification.body,
    );
  }

  Future<bool> openEmailClient({
    required String to,
    required String subject,
    required String body,
  }) async {
    try {
      final bool? opened = await _channel.invokeMethod<bool>(
        'openEmailClient',
        {
          'to': to,
          'subject': subject,
          'body': body,
        },
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('KilerceNotificationService.openEmailClient error: $e');
      return false;
    } catch (e) {
      debugPrint('KilerceNotificationService.openEmailClient error: $e');
      return false;
    }
  }

  void startAutoSync() {
    if (_pantryListener != null) return;
    _pantryListener = () {
      _pantrySyncDebounce?.cancel();
      _pantrySyncDebounce = Timer(const Duration(milliseconds: 600), () {
        unawaited(syncAllReminders());
      });
    };
    KilerService.instance.addListener(_pantryListener!);
  }

  void stopAutoSync() {
    _pantrySyncDebounce?.cancel();
    _pantrySyncDebounce = null;
    final listener = _pantryListener;
    if (listener != null) {
      KilerService.instance.removeListener(listener);
      _pantryListener = null;
    }
  }

  Future<bool> syncMorningMenuReminder({
    List<MealPlanEntry>? entries,
    Map<String, KilerRecipe>? recipeById,
    List<PantryItem>? pantryItems,
    bool allowImmediateTodayAlert = false,
  }) async {
    try {
      final settings = await loadSettings();
      if (!settings.morningMenuEnabled) {
        await _cancelMenuHorizon();
        return false;
      }

      final DateTime now = _nowProvider();
      final DateTime today = DateTime(now.year, now.month, now.day);
      final String todayIso = MealDateUtils.toIsoDate(today);
      final String horizonEndIso = MealDateUtils.toIsoDate(
        today.add(const Duration(days: KilerceReminderPlanner.horizonDays + 1)),
      );

      final List<MealPlanEntry> effectiveEntries;
      final Map<String, KilerRecipe> effectiveRecipeById;

      if (entries != null && recipeById != null) {
        effectiveEntries = entries;
        effectiveRecipeById = recipeById;
      } else {
        final repo = SqliteMealModuleRepository();
        final loaded = await Future.wait<dynamic>([
          repo.getEntriesForDateRange(todayIso, horizonEndIso),
          repo.getCustomRecipes(),
        ]);
        effectiveEntries = loaded[0] as List<MealPlanEntry>;
        effectiveRecipeById = RecipeRecommendationEngine.buildRecipeIndex(
          customRecipes: loaded[1] as List<KilerRecipe>,
        );
      }

      final List<PantryItem> effectivePantry =
          pantryItems ?? KilerService.instance.value.pantryItems;

      final HorizonReminderPlan plan =
          KilerceReminderPlanner.planMorningMenuHorizon(
        now: now,
        hour: settings.morningHour,
        minute: settings.morningMinute,
        entries: effectiveEntries,
        recipeById: effectiveRecipeById,
        pantryItems: effectivePantry,
        channelId: menuChannelId,
      );
      final bool scheduled = await _applyHorizonPlan(plan);

      if (allowImmediateTodayAlert && now.hour >= 7 && now.hour < 13) {
        final MorningTriggerWindow window = computeNextMorningTrigger(
          now: now,
          hour: settings.morningHour,
          minute: settings.morningMinute,
        );
        if (!window.isToday) {
          final todayPayload = buildMenuMissingNotificationPayload(
            dateIso: todayIso,
            entries: effectiveEntries,
            recipeById: effectiveRecipeById,
            pantryItems: effectivePantry,
          );
          if (todayPayload != null) {
            final prefs = await SharedPreferences.getInstance();
            if (prefs.getString(_prefMenuLastNotifiedDay) != todayIso) {
              final shown = await _showNotification(
                id: menuMissingNotificationId,
                channelId: menuChannelId,
                title: todayPayload.title,
                body: todayPayload.body,
              );
              if (shown) {
                await prefs.setString(_prefMenuLastNotifiedDay, todayIso);
              }
            }
          }
        }
      }

      return scheduled;
    } catch (e) {
      debugPrint('KilerceNotificationService.syncMorningMenuReminder error: $e');
      return false;
    }
  }

  Future<bool> syncExpiryReminder({List<PantryItem>? pantryItems}) async {
    try {
      final bool enabled = await KilerceNotificationPrefs.isSktEnabled();
      if (!enabled) {
        await cancelExpirySchedule();
        return false;
      }

      final List<PantryItem> effectivePantry =
          pantryItems ?? KilerService.instance.value.pantryItems;
      if (effectivePantry.isEmpty) {
        await cancelExpirySchedule();
        return false;
      }

      final settings = await loadSettings();
      final HorizonReminderPlan plan = KilerceReminderPlanner.planExpiryHorizon(
        now: _nowProvider(),
        morningHour: settings.morningHour,
        morningMinute: settings.morningMinute,
        pantryItems: effectivePantry,
        channelId: sktChannelId,
      );
      return await _applyHorizonPlan(plan);
    } catch (e) {
      debugPrint('KilerceNotificationService.syncExpiryReminder error: $e');
      return false;
    }
  }

  Future<bool> _applyHorizonPlan(HorizonReminderPlan plan) async {
    for (final int cancelId in plan.toCancelIds) {
      await _cancelReminder(cancelId);
    }
    bool anyScheduled = false;
    for (final ScheduledReminderSpec spec in plan.toSchedule) {
      final bool ok = await _scheduleReminder(
        id: spec.id,
        channelId: spec.channelId,
        title: spec.title,
        body: spec.body,
        triggerAtMillis: spec.triggerAtMillis,
      );
      if (ok) anyScheduled = true;
    }
    return anyScheduled;
  }

  Future<void> _cancelMenuHorizon() async {
    for (int offset = 0; offset < KilerceReminderPlanner.horizonDays; offset++) {
      await _cancelReminder(KilerceReminderPlanner.menuBaseId + offset);
    }
  }

  Future<void> cancelExpirySchedule() async {
    await _cancelReminder(KilerceReminderPlanner.legacyExpiryId);
    for (int offset = 0; offset < KilerceReminderPlanner.horizonDays; offset++) {
      await _cancelReminder(KilerceReminderPlanner.expiryBaseId + offset);
    }
  }

  Future<void> syncAllReminders({bool allowImmediateTodayAlert = false}) async {
    await Future.wait([
      syncMorningMenuReminder(
        allowImmediateTodayAlert: allowImmediateTodayAlert,
      ),
      syncExpiryReminder(),
    ]);
  }

  Future<bool> _showNotification({
    required int id,
    required String channelId,
    required String title,
    required String body,
  }) async {
    try {
      final bool? shown = await _channel.invokeMethod<bool>(
        'showNotification',
        {
          'id': id,
          'channelId': channelId,
          'title': title,
          'body': body,
        },
      );
      return shown ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('KilerceNotificationService._showNotification error: $e');
      return false;
    } catch (e) {
      debugPrint('KilerceNotificationService._showNotification error: $e');
      return false;
    }
  }

  Future<bool> _scheduleReminder({
    required int id,
    required String channelId,
    required String title,
    required String body,
    required int triggerAtMillis,
  }) async {
    try {
      final bool? scheduled = await _channel.invokeMethod<bool>(
        'scheduleReminder',
        {
          'id': id,
          'channelId': channelId,
          'title': title,
          'body': body,
          'triggerAtMillis': triggerAtMillis,
        },
      );
      return scheduled ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('KilerceNotificationService._scheduleReminder error: $e');
      return false;
    } catch (e) {
      debugPrint('KilerceNotificationService._scheduleReminder error: $e');
      return false;
    }
  }

  Future<void> _cancelReminder(int id) async {
    try {
      await _channel.invokeMethod<bool>('cancelReminder', {'id': id});
    } on MissingPluginException {
      // No native platform channel in unit tests.
    } on PlatformException catch (e) {
      debugPrint('KilerceNotificationService._cancelReminder error: $e');
    } catch (e) {
      debugPrint('KilerceNotificationService._cancelReminder error: $e');
    }
  }
}
