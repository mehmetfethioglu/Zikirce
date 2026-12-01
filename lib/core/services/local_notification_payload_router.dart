import 'dart:async';

/// Yerel bildirim payload yönlendiricisi ve cold-start tampon yönetimi.
abstract final class LocalNotificationPayloadRouter {
  static final StreamController<String> notificationPayloadTapped =
      StreamController<String>.broadcast();
  static String? _pendingLaunchNotificationPayload;

  static final StreamController<({String prayerName, String dateStr})>
      pendingPrayerNotificationTapped =
      StreamController<({String prayerName, String dateStr})>.broadcast();
  static ({String prayerName, String dateStr})? _pendingLaunchPrayerTap;

  static final StreamController<int> pendingFarzNotificationTapped =
      StreamController<int>.broadcast();
  static final StreamController<String> pendingSpiritualNotificationTapped =
      StreamController<String>.broadcast();

  static String? consumeInitialNotificationPayload() {
    final pending = _pendingLaunchNotificationPayload;
    _pendingLaunchNotificationPayload = null;
    return pending;
  }

  static ({String prayerName, String dateStr})?
      consumeInitialPrayerNotificationTap() {
    final pending = _pendingLaunchPrayerTap;
    _pendingLaunchPrayerTap = null;
    return pending;
  }

  static void dispatchNotificationPayload(String? payload) {
    final trimmed = payload?.trim() ?? '';
    if (trimmed.isEmpty) return;

    if (notificationPayloadTapped.hasListener) {
      notificationPayloadTapped.add(trimmed);
    } else {
      _pendingLaunchNotificationPayload = trimmed;
    }

    if (trimmed.startsWith('prayer_question|')) {
      final parts = trimmed.split('|');
      if (parts.length >= 3) {
        final tap = (prayerName: parts[1], dateStr: parts[2]);
        if (pendingPrayerNotificationTapped.hasListener) {
          pendingPrayerNotificationTapped.add(tap);
        } else {
          _pendingLaunchPrayerTap = tap;
        }
      }
    } else if (trimmed.startsWith('farz_article|')) {
      final parts = trimmed.split('|');
      if (parts.length >= 2) {
        final farzId = int.tryParse(parts[1]);
        if (farzId != null) {
          pendingFarzNotificationTapped.add(farzId);
        }
      }
    } else if (trimmed.startsWith('special_spiritual|')) {
      final parts = trimmed.split('|');
      if (parts.length >= 2) {
        pendingSpiritualNotificationTapped.add(parts[1]);
      }
    }
  }
}
