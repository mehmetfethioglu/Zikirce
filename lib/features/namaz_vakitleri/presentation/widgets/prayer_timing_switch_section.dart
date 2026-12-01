import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../settings/providers/settings_provider.dart';

/// 6 namaz vakti giriş bildirimini ve dakika/özel saat seçimini yöneten kart.
class PrayerTimingSwitchSection extends StatelessWidget {
  final SettingsState settings;
  final SettingsNotifier settingsNotifier;
  final AppThemeColors colors;
  final bool isTr;

  const PrayerTimingSwitchSection({
    super.key,
    required this.settings,
    required this.settingsNotifier,
    required this.colors,
    required this.isTr,
  });

  static const List<({String key, String titleTr, String titleEn, String emoji})>
      _prayers = [
    (key: 'İmsak', titleTr: 'İmsak', titleEn: 'Fajr (Imsak)', emoji: '🌙'),
    (key: 'Güneş', titleTr: 'Güneş', titleEn: 'Sunrise', emoji: '🌅'),
    (key: 'Öğle', titleTr: 'Öğle', titleEn: 'Dhuhr', emoji: '☀️'),
    (key: 'İkindi', titleTr: 'İkindi', titleEn: 'Asr', emoji: '🌤️'),
    (key: 'Akşam', titleTr: 'Akşam', titleEn: 'Maghrib', emoji: '🌆'),
    (key: 'Yatsı', titleTr: 'Yatsı', titleEn: 'Isha', emoji: '🌃'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        children: [
          for (int i = 0; i < _prayers.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 48),
            _PrayerTimingSwitchTile(
              title: isTr ? _prayers[i].titleTr : _prayers[i].titleEn,
              emoji: _prayers[i].emoji,
              value: settings.prayerNotifications[_prayers[i].key] ?? true,
              offsetMins: settings.prayerOffsets[_prayers[i].key] ?? 0,
              customTime: settings.prayerCustomTimes[_prayers[i].key] ?? '',
              onChanged: (val) {
                HapticService.selectionClick();
                settingsNotifier.togglePrayerNotification(_prayers[i].key, val);
              },
              onTimingSelected: (mins, custom) {
                settingsNotifier.setPrayerTiming(
                  _prayers[i].key,
                  offsetMinutes: mins,
                  customTime: custom,
                );
              },
              colors: colors,
              isTr: isTr,
            ),
          ],
        ],
      ),
    );
  }
}

class _PrayerTimingSwitchTile extends StatelessWidget {
  final String title;
  final String emoji;
  final bool value;
  final int offsetMins;
  final String customTime;
  final ValueChanged<bool> onChanged;
  final void Function(int offsetMinutes, String customTime) onTimingSelected;
  final AppThemeColors colors;
  final bool isTr;

  const _PrayerTimingSwitchTile({
    required this.title,
    required this.emoji,
    required this.value,
    required this.offsetMins,
    required this.customTime,
    required this.onChanged,
    required this.onTimingSelected,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    final String timingLabel;
    if (customTime.isNotEmpty) {
      timingLabel = isTr ? 'Saat: $customTime' : 'At $customTime';
    } else if (offsetMins > 0) {
      timingLabel = isTr ? '$offsetMins dk önce' : '$offsetMins min before';
    } else {
      timingLabel = isTr ? 'Tam Vaktinde' : 'On Time';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 19)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.primaryText),
            ),
          ),
          if (value)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => showPrayerTimingDialog(
                context: context,
                title: title,
                currentOffset: offsetMins,
                currentCustomTime: customTime,
                colors: colors,
                isTr: isTr,
                onSelected: onTimingSelected,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.pageBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.borderStroke),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.schedule_rounded, size: 13, color: colors.accent),
                    const SizedBox(width: 4),
                    Text(timingLabel, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: colors.primaryText)),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 4),
          Switch(value: value, activeThumbColor: colors.accent, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Tek bir vakit için bildirim erken uyarısı veya özel saat seçim çekmecesi.
Future<void> showPrayerTimingDialog({
  required BuildContext context,
  required String title,
  required int currentOffset,
  required String currentCustomTime,
  required AppThemeColors colors,
  required bool isTr,
  required void Function(int offsetMinutes, String customTime) onSelected,
}) async {
  HapticService.selectionClick();
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PrayerTimingPickerSheet(
      hostContext: context,
      title: title,
      currentOffset: currentOffset,
      currentCustomTime: currentCustomTime,
      colors: colors,
      isTr: isTr,
      onSelected: onSelected,
    ),
  );
}

class _PrayerTimingPickerSheet extends StatelessWidget {
  final BuildContext hostContext;
  final String title;
  final int currentOffset;
  final String currentCustomTime;
  final AppThemeColors colors;
  final bool isTr;
  final void Function(int offsetMinutes, String customTime) onSelected;

  const _PrayerTimingPickerSheet({
    required this.hostContext,
    required this.title,
    required this.currentOffset,
    required this.currentCustomTime,
    required this.colors,
    required this.isTr,
    required this.onSelected,
  });

  static const _presets = [
    (mins: 0, labelTr: '🕌 Tam Vaktinde (Ezan Vakti)', labelEn: '🕌 On Exact Prayer Time'),
    (mins: 15, labelTr: '⏰ Vaktinden 15 Dakika Önce', labelEn: '⏰ 15 Minutes Before'),
    (mins: 30, labelTr: '⏰ Vaktinden 30 Dakika Önce', labelEn: '⏰ 30 Minutes Before'),
    (mins: 45, labelTr: '⏰ Vaktinden 45 Dakika Önce', labelEn: '⏰ 45 Minutes Before'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isTr ? '$title Bildirim & Hatırlatma Saati' : '$title Notification Timing',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colors.primaryText),
            ),
            const SizedBox(height: 12),
            ..._presets.map((opt) {
              final selected = currentCustomTime.isEmpty && currentOffset == opt.mins;
              return ListTile(
                dense: true,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                title: Text(
                  isTr ? opt.labelTr : opt.labelEn,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected ? colors.accent : colors.primaryText,
                  ),
                ),
                trailing: selected ? Icon(Icons.check_circle_rounded, color: colors.accent) : null,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelected(opt.mins, '');
                },
              );
            }),
            ListTile(
              dense: true,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: Icon(Icons.access_time_filled_rounded, color: colors.accent),
              title: Text(
                currentCustomTime.isNotEmpty
                    ? (isTr ? 'Özel Saat Seçildi: $currentCustomTime (Değiştir)' : 'Custom Time: $currentCustomTime (Change)')
                    : (isTr ? 'Özel Saat Seç (Saat:Dakika)' : 'Pick Custom Clock Time (HH:mm)'),
                style: TextStyle(fontWeight: FontWeight.bold, color: colors.primaryText),
              ),
              onTap: () async {
                Navigator.of(context).pop();
                int initH = 12;
                int initM = 0;
                if (currentCustomTime.contains(':')) {
                  final parts = currentCustomTime.split(':');
                  initH = int.tryParse(parts[0]) ?? 12;
                  initM = int.tryParse(parts[1]) ?? 0;
                }
                final picked = await showTimePicker(
                  context: hostContext,
                  initialTime: TimeOfDay(hour: initH, minute: initM),
                );
                if (picked != null) {
                  final hhmm =
                      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  onSelected(0, hhmm);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
