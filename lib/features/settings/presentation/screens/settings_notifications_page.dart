import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../namaz_vakitleri/presentation/widgets/prayer_notification_settings_sheet.dart';
import '../../providers/settings_provider.dart';
import '../widgets/settings_avatar_and_modals.dart';
import '../widgets/settings_ios_list_kit.dart';

/// Tam sayfa Bildirimler & Pil Koruması ayarları ekranı.
class SettingsNotificationsPage extends ConsumerWidget {
  const SettingsNotificationsPage({super.key});

  Future<void> _pickTime(
    BuildContext context,
    String initialTime,
    ValueChanged<String> onSelected,
  ) async {
    final parts = initialTime.split(':');
    final hour = int.tryParse(parts.first) ?? 9;
    final minute = int.tryParse(parts.last) ?? 0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );
    if (picked != null) {
      final h = picked.hour.toString().padLeft(2, '0');
      final m = picked.minute.toString().padLeft(2, '0');
      onSelected('$h:$m');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final settings = ref.watch(userSettingsProvider);
    final notifier = ref.read(userSettingsProvider.notifier);

    return SettingsDetailScaffold(
      title: l10n.settingsNotificationsSection,
      children: [
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Günlük Hatırlatıcılar' : 'Daily Reminders',
        ),
        SettingsGroupedCard(
          children: [
            SettingsSwitchTile(
              icon: Icons.touch_app_rounded,
              iconBgColor: const Color(0xFFFF3B30),
              title: l10n.settingsDhikrReminder,
              subtitle: l10n.settingsDhikrReminderDesc,
              value: settings.isZikirReminderEnabled,
              trailingExtra: settings.isZikirReminderEnabled
                  ? _TimePillButton(
                      time: settings.zikirReminderTime,
                      colors: colors,
                      onTap: () => _pickTime(
                        context,
                        settings.zikirReminderTime,
                        notifier.setZikirReminderTime,
                      ),
                    )
                  : null,
              onChanged: notifier.toggleZikirReminder,
            ),
            SettingsSwitchTile(
              icon: Icons.menu_book_rounded,
              iconBgColor: const Color(0xFF34C759),
              title: l10n.settingsQuranReminder,
              subtitle: l10n.settingsQuranReminderDesc,
              value: settings.isQuranReminderEnabled,
              trailingExtra: settings.isQuranReminderEnabled
                  ? _TimePillButton(
                      time: settings.quranReminderTime,
                      colors: colors,
                      onTap: () => _pickTime(
                        context,
                        settings.quranReminderTime,
                        notifier.setQuranReminderTime,
                      ),
                    )
                  : null,
              onChanged: notifier.toggleQuranReminder,
            ),
          ],
        ),
        SettingsSectionLabel(
          title: l10n.settingsPrayerNotifications,
        ),
        _PrayerNotificationsCard(
          settings: settings,
          notifier: notifier,
          colors: colors,
          l10n: l10n,
        ),
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Arka Plan & Pil Koruması' : 'Background & Battery',
        ),
        SettingsGroupedCard(
          children: [
            SettingsNavigationTile(
              icon: Icons.battery_saver_rounded,
              iconBgColor: const Color(0xFFFF9500),
              title: l10n.settingsBatteryOptimization,
              subtitle: l10n.translate('Settings_BatteryOptimizationDesc'),
              onTap: () => showSettingsBatteryOptimizationModal(context, colors),
            ),
          ],
        ),
      ],
    );
  }
}

class _TimePillButton extends StatelessWidget {
  final String time;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _TimePillButton({
    required this.time,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colors.cardBackgroundAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.borderStroke),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_rounded, size: 14, color: colors.accent),
            const SizedBox(width: 4),
            Text(
              time,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12.5,
                color: colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerNotificationsCard extends StatelessWidget {
  final SettingsState settings;
  final SettingsNotifier notifier;
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const _PrayerNotificationsCard({
    required this.settings,
    required this.notifier,
    required this.colors,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final activeCount = settings.prayerNotifications.values.where((v) => v).length;
    final sub = settings.isNamazReminderEnabled
        ? (l10n.isTurkish
            ? 'Açık ($activeCount vakit aktif • Hatırlatma: ${settings.kazaQuestionMinutesBefore} dk önce)'
            : 'On ($activeCount prayers active • Reminder: ${settings.kazaQuestionMinutesBefore} min before)')
        : (l10n.isTurkish
            ? 'Tüm vakit bildirimleri kapalı'
            : 'All prayer notifications off');

    return SettingsGroupedCard(
      children: [
        SettingsSwitchTile(
          icon: Icons.notifications_active_rounded,
          iconBgColor: const Color(0xFF0A84FF),
          title: l10n.settingsPrayerNotifications,
          subtitle: sub,
          value: settings.isNamazReminderEnabled,
          onChanged: notifier.toggleNamazReminder,
        ),
        if (settings.isNamazReminderEnabled) ...[
          SettingsNavigationTile(
            icon: Icons.schedule_rounded,
            iconBgColor: const Color(0xFF5856D6),
            title: l10n.isTurkish
                ? 'Vakit & Saat Ayarları'
                : 'Prayer & Time Settings',
            onTap: () {
              HapticService.selectionClick();
              PrayerNotificationSettingsSheet.show(context);
            },
          ),
          SettingsNavigationTile(
            icon: Icons.menu_book_rounded,
            iconBgColor: const Color(0xFF32ADE6),
            title: l10n.isTurkish ? 'Feraciye & Salâ' : 'Feraciye & Sala',
            onTap: () {
              HapticService.selectionClick();
              PrayerNotificationSettingsSheet.showVirtueSheet(context);
            },
          ),
        ],
      ],
    );
  }
}
