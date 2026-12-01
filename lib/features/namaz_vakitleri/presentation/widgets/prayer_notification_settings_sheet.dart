import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/battery_optimization_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../settings/providers/settings_provider.dart';
import 'prayer_kaza_question_card.dart';
import 'prayer_seasonal_notification_section.dart';
import 'prayer_sound_picker_card.dart';
import 'prayer_special_spiritual_section.dart';
import 'prayer_timing_switch_section.dart';
import '../screens/spiritual_virtue_screen.dart';

/// Namaz vakti bildirimleri, ses seçimi, hatırlatıcı ve Feraciye/Salâ ayar çekmecesi.
class PrayerNotificationSettingsSheet extends ConsumerWidget {
  const PrayerNotificationSettingsSheet({super.key});

  static Future<void> show(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PrayerNotificationSettingsSheet(),
    );
    await SoundPoolService.stopPreview();
  }

  static Future<void> showVirtueSheet(
    BuildContext context, {
    String initialTab = 'feraciye',
    Duration? autoPlayFrom,
  }) async {
    await SpiritualVirtueScreen.open(
      context,
      initialTab: initialTab,
      autoPlayFrom: autoPlayFrom,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTr = context.l10n.isTurkish;
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final isMasterEnabled = settings.isNamazReminderEnabled;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: colors.borderStroke, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            _SheetHeaderRow(colors: colors, isDark: isDark, isTr: isTr),
            const SizedBox(height: 16),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                children: [
                  _MasterNamazSwitchCard(
                    isMasterEnabled: isMasterEnabled,
                    isDark: isDark,
                    isTr: isTr,
                    colors: colors,
                    onChanged: (val) {
                      HapticService.selectionClick();
                      settingsNotifier.toggleNamazReminder(val);
                    },
                  ),
                  const SizedBox(height: 16),
                  AnimatedOpacity(
                    opacity: isMasterEnabled ? 1.0 : 0.45,
                    duration: const Duration(milliseconds: 200),
                    child: IgnorePointer(
                      ignoring: !isMasterEnabled,
                      child: _NotificationSettingsBody(
                        settings: settings,
                        settingsNotifier: settingsNotifier,
                        colors: colors,
                        isTr: isTr,
                      ),
                    ),
                  ),
                  _ExactAlarmGuideTile(colors: colors, isTr: isTr),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetHeaderRow extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final bool isTr;

  const _SheetHeaderRow({required this.colors, required this.isDark, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Text('🔔', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isTr ? 'Bildirim Ayarları' : 'Notification Settings',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primaryText),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close_rounded),
          color: colors.secondaryText,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _MasterNamazSwitchCard extends StatelessWidget {
  final bool isMasterEnabled;
  final bool isDark;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<bool> onChanged;

  const _MasterNamazSwitchCard({
    required this.isMasterEnabled,
    required this.isDark,
    required this.isTr,
    required this.colors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMasterEnabled ? colors.accent.withValues(alpha: 0.5) : colors.borderStroke,
          width: 1.0,
        ),
      ),
      child: SwitchListTile(
        secondary: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isMasterEnabled ? colors.accent.withValues(alpha: isDark ? 0.25 : 0.12) : colors.pageBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(isMasterEnabled ? '🔔' : '🔕', style: const TextStyle(fontSize: 18)),
        ),
        title: Text(
          isTr ? 'Namaz Vakti Bildirimleri' : 'Prayer Time Notifications',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: colors.primaryText),
        ),
        subtitle: Text(
          isMasterEnabled
              ? (isTr ? 'Vakit girişlerinde ve hatırlatmalarda bildirim alırsınız' : 'Receive notifications at prayer times')
              : (isTr ? 'Tüm namaz vakti bildirimleri kapalı' : 'All prayer notifications are silenced'),
          style: TextStyle(fontSize: 11.5, color: isMasterEnabled ? colors.accent : colors.secondaryTextAlt),
        ),
        value: isMasterEnabled,
        activeThumbColor: colors.accent,
        onChanged: onChanged,
      ),
    );
  }
}

class _NotificationSettingsBody extends StatelessWidget {
  final SettingsState settings;
  final SettingsNotifier settingsNotifier;
  final AppThemeColors colors;
  final bool isTr;

  const _NotificationSettingsBody({
    required this.settings,
    required this.settingsNotifier,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: colors.secondaryTextAlt, letterSpacing: 0.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(isTr ? 'VAKİT BİLDİRİM SESİ' : 'PRAYER NOTIFICATION SOUND', style: labelStyle),
        const SizedBox(height: 8),
        PrayerSoundPickerCard(
          selectedSound: settings.selectedPrayerSound,
          onSelectSound: settingsNotifier.setSelectedPrayerSound,
          colors: colors,
          isTr: isTr,
        ),
        const SizedBox(height: 20),
        Text(isTr ? 'VAKİT GİRİŞ BİLDİRİMLERİ VE SAAT AYARI' : 'PRAYER ENTRY NOTIFICATIONS & TIMING', style: labelStyle),
        const SizedBox(height: 8),
        PrayerTimingSwitchSection(settings: settings, settingsNotifier: settingsNotifier, colors: colors, isTr: isTr),
        const SizedBox(height: 20),
        Text(isTr ? 'NAMAZ TAKİP VE HATIRLATMA BİLDİRİMİ SAATİ' : 'PRAYER TRACKING & REMINDER TIMING', style: labelStyle),
        const SizedBox(height: 8),
        PrayerKazaQuestionCard(settings: settings, settingsNotifier: settingsNotifier, colors: colors, isTr: isTr),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(isTr ? 'CUMA GECESİ & CUMA SALÂ / FERACİYE VAKİTLERİ' : 'THURSDAY & FRIDAY FERACIYE / SALA RECITATIONS', style: labelStyle),
            ),
            InkWell(
              onTap: () {
                HapticService.selectionClick();
                PrayerNotificationSettingsSheet.showVirtueSheet(context);
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.accent.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('📖', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(isTr ? 'Fazileti ve Anlamı' : 'Virtue & Meaning', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: colors.accent)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        PrayerSpecialSpiritualSection(
          settings: settings,
          settingsNotifier: settingsNotifier,
          colors: colors,
          isTr: isTr,
          onOpenVirtueSheet: (tab) => PrayerNotificationSettingsSheet.showVirtueSheet(context, initialTab: tab),
        ),
        const SizedBox(height: 16),
        const PrayerSeasonalNotificationSection(),
        const SizedBox(height: 16),
        _TestNotificationButton(selectedSound: settings.selectedPrayerSound, colors: colors, isTr: isTr),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _TestNotificationButton extends StatelessWidget {
  final String selectedSound;
  final AppThemeColors colors;
  final bool isTr;

  const _TestNotificationButton({required this.selectedSound, required this.colors, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () async {
        HapticService.selectionClick();
        try {
          await LocalNotificationService.showTestNotification(sound: selectedSound);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(isTr ? 'Örnek bildirim gönderildi! 🔔 ($selectedSound)' : 'Sample notification sent! 🔔 ($selectedSound)'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } catch (e) {
          debugPrint('[PrayerNotificationSettingsSheet] sample notification error: $e');
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(isTr ? 'Bildirim gönderilemedi: $e' : 'Notification failed: $e'), behavior: SnackBarBehavior.floating),
            );
          }
        }
      },
      icon: const Icon(Icons.notifications_active_outlined, size: 18),
      label: Text(isTr ? 'Bildirimi Test Et' : 'Test Notification'),
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.accent,
        side: BorderSide(color: colors.accent.withValues(alpha: 0.4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

class _ExactAlarmGuideTile extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const _ExactAlarmGuideTile({required this.colors, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: BatteryOptimizationService.openExactAlarmSettings,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.pageBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.borderStroke.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Text('⏰', style: TextStyle(fontSize: 15)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isTr ? 'Xiaomi / Android 14 için Alarmlar ve Hatırlatıcılar İznini Kontrol Edin' : 'Check Alarms & Reminders Permission for Xiaomi / Android 14',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: colors.secondaryTextAlt),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 16, color: colors.secondaryTextAlt),
          ],
        ),
      ),
    );
  }
}
