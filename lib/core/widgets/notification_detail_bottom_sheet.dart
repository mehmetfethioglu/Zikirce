import 'package:flutter/material.dart';
import '../../app/router/app_deep_link_router.dart';
import '../../features/namaz_vakitleri/presentation/screens/fiqh_library_screen.dart';
import '../../features/namaz_vakitleri/presentation/widgets/prayer_notification_settings_sheet.dart';
import '../services/haptic_service.dart';
import '../services/ios_alarmkit_service.dart';
import 'notification_info_sheet.dart';
import 'notification_prayer_question_sheet.dart';

/// Presents the notification detail bottom sheet on top of the active target route.
class NotificationDetailBottomSheet {
  const NotificationDetailBottomSheet._();

  static Future<void> show(
    BuildContext context, {
    required NotificationDetailSpec spec,
  }) async {
    if (!context.mounted) return;

    switch (spec.kind) {
      case NotificationDetailKind.specialSpiritual:
        final tab = spec.spiritualVirtueTab ?? 'feraciye';
        await PrayerNotificationSettingsSheet.showVirtueSheet(
          context,
          initialTab: tab,
          autoPlayFrom: IosAlarmKitService.resumePositionForSoundKey(tab),
        );
        return;
      case NotificationDetailKind.prayerTimeFarz:
        if (spec.farzId != null) {
          final shown = await FiqhLibraryScreen.showFarzDetailSheet(
            context,
            farzId: spec.farzId!,
            prayerName: spec.prayerName,
          );
          if (shown || !context.mounted) return;
        }
        await _showInfoSheet(context, spec);
        return;
      case NotificationDetailKind.prayerQuestion:
        await showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => NotificationPrayerQuestionSheet(
            prayerName: spec.prayerName ?? 'Namaz',
            dateStr: spec.dateStr,
          ),
        );
        return;
      case NotificationDetailKind.quranReminder:
      case NotificationDetailKind.quranAudioDownload:
      case NotificationDetailKind.zikirReminder:
      case NotificationDetailKind.kazaReminder:
      case NotificationDetailKind.irfanReminder:
      case NotificationDetailKind.statsReminder:
        await _showInfoSheet(context, spec);
        return;
    }
  }

  static Future<void> _showInfoSheet(
    BuildContext context,
    NotificationDetailSpec spec,
  ) async {
    HapticService.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NotificationInfoBottomSheet(spec: spec),
    );
  }
}
