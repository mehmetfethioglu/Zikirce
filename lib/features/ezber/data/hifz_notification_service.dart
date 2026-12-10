import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/local_notification_channels.dart';
import '../../../core/services/local_notification_service.dart';
import '../../../core/session/user_session.dart';
import '../domain/hifz_fsrs_models.dart';

/// Session-scoped notification preferences for daily hifz reminders and fading alerts.
class HifzReminderSettings {
  final bool isMorningEnabled;
  final String morningTime;
  final bool isEveningEnabled;
  final String eveningTime;
  final bool isFadingAlertEnabled;

  const HifzReminderSettings({
    this.isMorningEnabled = false,
    this.morningTime = '06:30',
    this.isEveningEnabled = false,
    this.eveningTime = '20:30',
    this.isFadingAlertEnabled = false,
  });

  HifzReminderSettings copyWith({
    bool? isMorningEnabled,
    String? morningTime,
    bool? isEveningEnabled,
    String? eveningTime,
    bool? isFadingAlertEnabled,
  }) {
    return HifzReminderSettings(
      isMorningEnabled: isMorningEnabled ?? this.isMorningEnabled,
      morningTime: morningTime ?? this.morningTime,
      isEveningEnabled: isEveningEnabled ?? this.isEveningEnabled,
      eveningTime: eveningTime ?? this.eveningTime,
      isFadingAlertEnabled: isFadingAlertEnabled ?? this.isFadingAlertEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'isMorningEnabled': isMorningEnabled,
        'morningTime': morningTime,
        'isEveningEnabled': isEveningEnabled,
        'eveningTime': eveningTime,
        'isFadingAlertEnabled': isFadingAlertEnabled,
      };

  factory HifzReminderSettings.fromJson(Map<String, dynamic> json) {
    return HifzReminderSettings(
      isMorningEnabled: json['isMorningEnabled'] == true,
      morningTime: json['morningTime']?.toString() ?? '06:30',
      isEveningEnabled: json['isEveningEnabled'] == true,
      eveningTime: json['eveningTime']?.toString() ?? '20:30',
      isFadingAlertEnabled: json['isFadingAlertEnabled'] == true,
    );
  }
}

/// Persists hifz notification settings and schedules local reminders safely.
abstract final class HifzNotificationService {
  static const String _prefKeyBase = 'Hifz_ReminderSettings_v1';

  static String _scopedKey(String sessionId) =>
      (sessionId.isEmpty || sessionId == UserSession.defaultSessionId)
          ? _prefKeyBase
          : '${_prefKeyBase}_$sessionId';

  static Future<HifzReminderSettings> loadSettings(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scopedKey(sessionId)) ??
        ((sessionId == UserSession.defaultSessionId)
            ? prefs.getString(_prefKeyBase)
            : null);
    if (raw == null || raw.isEmpty) return const HifzReminderSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HifzReminderSettings.fromJson(decoded);
      }
    } catch (e) {
      debugPrint('[HifzNotificationService] Failed decoding settings: $e');
    }
    return const HifzReminderSettings();
  }

  static Future<void> saveSettings(
    String sessionId,
    HifzReminderSettings settings,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(settings.toJson());
    await prefs.setString(_scopedKey(sessionId), encoded);
    if (sessionId == UserSession.defaultSessionId) {
      await prefs.setString(_prefKeyBase, encoded);
    }
  }

  static Future<void> saveAndSchedule({
    required String sessionId,
    required HifzReminderSettings settings,
    HifzDailyQueue? queue,
  }) async {
    await saveSettings(sessionId, settings);

    final hamTarget = queue != null
        ? 'Bugünkü Ham dersin: Sayfa ${queue.hamPageId} (${queue.hamSurahName}).'
        : 'Zihnin en berrak vakti — bugünkü Ham dersin seni bekliyor.';

    await LocalNotificationService.scheduleCustomDailyReminder(
      id: NotificationIds.hifzMorningReminderNotificationId,
      timeHhmm: settings.morningTime,
      isEnabled: settings.isMorningEnabled,
      defaultHour: 6,
      defaultMinute: 30,
      title: '🌅 Seher Vakti Ham Ders',
      body: hamTarget,
      payload: 'hifz_reminder',
      logLabel: 'Hifz morning reminder',
    );

    final dueCount = queue?.totalDueCount ?? 0;
    final eveningBody = dueCount > 0
        ? '$dueCount sayfa tekrar vakti geldi; uyumadan Pişmiş & Has tekrarını tamamla.'
        : 'Bugün ezberlediğin ayetleri uyumadan 2 dakika gözden geçir.';

    await LocalNotificationService.scheduleCustomDailyReminder(
      id: NotificationIds.hifzEveningReminderNotificationId,
      timeHhmm: settings.eveningTime,
      isEnabled: settings.isEveningEnabled,
      defaultHour: 20,
      defaultMinute: 30,
      title: '🌙 Akşam Hafızlık Tekrarı',
      body: eveningBody,
      payload: 'hifz_reminder',
      logLabel: 'Hifz evening reminder',
    );

    final fadingCount = queue?.fadingPagesCount ?? 0;
    if (settings.isFadingAlertEnabled && fadingCount > 0) {
      await LocalNotificationService.scheduleCustomDailyReminder(
        id: NotificationIds.hifzFadingAlertNotificationId,
        timeHhmm: '14:00',
        isEnabled: true,
        defaultHour: 14,
        defaultMinute: 0,
        title: '🛡️ Unutma Riski Uyarısı',
        body: '$fadingCount sayfanın hafıza gücü %85 altına düştü. 3 dakikalık tekrar korur.',
        payload: 'hifz_reminder',
        logLabel: 'Hifz fading alert',
      );
    } else {
      await LocalNotificationService.cancelNotificationById(
        NotificationIds.hifzFadingAlertNotificationId,
      );
    }
  }
}
