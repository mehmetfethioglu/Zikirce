import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../settings/providers/settings_provider.dart';

/// Perşembe Feraciye Duası, Perşembe Gecesi Salâsı ve Cuma Salâsı vakit kartları.
class PrayerSpecialSpiritualSection extends StatelessWidget {
  final SettingsState settings;
  final SettingsNotifier settingsNotifier;
  final AppThemeColors colors;
  final bool isTr;
  final void Function(String initialTab) onOpenVirtueSheet;

  const PrayerSpecialSpiritualSection({
    super.key,
    required this.settings,
    required this.settingsNotifier,
    required this.colors,
    required this.isTr,
    required this.onOpenVirtueSheet,
  });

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
          _SpiritualReminderItemCard(
            colors: colors,
            isTr: isTr,
            emoji: '🤲',
            title: isTr ? 'Perşembe Feraciye Duası' : 'Thursday Feraciye Prayer',
            subtitle: settings.feraciyeCustomTime.isNotEmpty
                ? (isTr ? 'Her Perşembe saat ${settings.feraciyeCustomTime}\'da okunur' : 'Every Thursday at ${settings.feraciyeCustomTime}')
                : (isTr ? 'Perşembe akşam namazından ${settings.feraciyeMinutesBefore} dk önce okunur' : 'Thursday ${settings.feraciyeMinutesBefore} min before Maghrib'),
            isEnabled: settings.isFeraciyeEnabled,
            onToggle: (val) {
              HapticService.selectionClick();
              settingsNotifier.toggleFeraciyeNotification(val);
            },
            minutesBefore: settings.feraciyeMinutesBefore,
            customTime: settings.feraciyeCustomTime,
            minutePresets: const [15, 30, 45],
            previewKey: 'feraciye',
            virtueTab: 'feraciye',
            onOpenVirtueSheet: onOpenVirtueSheet,
            onSelectMinutes: (mins) {
              HapticService.selectionClick();
              settingsNotifier.setFeraciyeTiming(minutesBefore: mins, customTime: '');
            },
            onSelectCustomTime: (hhmm) => settingsNotifier.setFeraciyeTiming(customTime: hhmm),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          _SpiritualReminderItemCard(
            colors: colors,
            isTr: isTr,
            emoji: '🕌',
            title: isTr ? 'Perşembe Yatsı Öncesi Salâ' : 'Thursday Night Sala',
            subtitle: settings.thursdaySelaCustomTime.isNotEmpty
                ? (isTr ? 'Her Perşembe saat ${settings.thursdaySelaCustomTime}\'da salâ okunur' : 'Every Thursday at ${settings.thursdaySelaCustomTime}')
                : (isTr ? 'Perşembe yatsı namazından ${settings.thursdaySelaMinutesBefore} dk önce salâ okunur' : 'Thursday ${settings.thursdaySelaMinutesBefore} min before Isha'),
            isEnabled: settings.isThursdaySelaEnabled,
            onToggle: (val) {
              HapticService.selectionClick();
              settingsNotifier.toggleThursdaySelaNotification(val);
            },
            minutesBefore: settings.thursdaySelaMinutesBefore,
            customTime: settings.thursdaySelaCustomTime,
            minutePresets: const [15, 30, 45],
            previewKey: 'sela',
            virtueTab: 'sela',
            onOpenVirtueSheet: onOpenVirtueSheet,
            onSelectMinutes: (mins) {
              HapticService.selectionClick();
              settingsNotifier.setThursdaySelaTiming(minutesBefore: mins, customTime: '');
            },
            onSelectCustomTime: (hhmm) => settingsNotifier.setThursdaySelaTiming(customTime: hhmm),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          _SpiritualReminderItemCard(
            colors: colors,
            isTr: isTr,
            emoji: '🕋',
            title: isTr ? 'Cuma Namazı Öncesi Salâ' : 'Friday Jumu\'ah Sala',
            subtitle: settings.fridaySelaCustomTime.isNotEmpty
                ? (isTr ? 'Her Cuma saat ${settings.fridaySelaCustomTime}\'da salâ okunur' : 'Every Friday at ${settings.fridaySelaCustomTime}')
                : (isTr ? 'Cuma namazından ${settings.fridaySelaMinutesBefore} dk önce salâ okunur' : 'Friday ${settings.fridaySelaMinutesBefore} min before Jumu\'ah'),
            isEnabled: settings.isFridaySelaEnabled,
            onToggle: (val) {
              HapticService.selectionClick();
              settingsNotifier.toggleFridaySelaNotification(val);
            },
            minutesBefore: settings.fridaySelaMinutesBefore,
            customTime: settings.fridaySelaCustomTime,
            minutePresets: const [30, 45, 60],
            previewKey: 'sela',
            virtueTab: 'sela',
            onOpenVirtueSheet: onOpenVirtueSheet,
            onSelectMinutes: (mins) {
              HapticService.selectionClick();
              settingsNotifier.setFridaySelaTiming(minutesBefore: mins, customTime: '');
            },
            onSelectCustomTime: (hhmm) => settingsNotifier.setFridaySelaTiming(customTime: hhmm),
          ),
        ],
      ),
    );
  }
}

class _SpiritualReminderItemCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final String emoji;
  final String title;
  final String subtitle;
  final bool isEnabled;
  final ValueChanged<bool> onToggle;
  final int minutesBefore;
  final String customTime;
  final List<int> minutePresets;
  final String previewKey;
  final String virtueTab;
  final void Function(String initialTab) onOpenVirtueSheet;
  final ValueChanged<int> onSelectMinutes;
  final ValueChanged<String> onSelectCustomTime;

  const _SpiritualReminderItemCard({
    required this.colors,
    required this.isTr,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.isEnabled,
    required this.onToggle,
    required this.minutesBefore,
    required this.customTime,
    required this.minutePresets,
    required this.previewKey,
    required this.virtueTab,
    required this.onOpenVirtueSheet,
    required this.onSelectMinutes,
    required this.onSelectCustomTime,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    HapticService.selectionClick();
                    onOpenVirtueSheet(virtueTab);
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11, color: isEnabled ? colors.accent : colors.secondaryTextAlt, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              ValueListenableBuilder<String?>(
                valueListenable: SoundPoolService.activePreviewSound,
                builder: (context, activePreview, _) {
                  final isPlaying = activePreview == previewKey;
                  return IconButton(
                    tooltip: isTr ? 'Sesi Dinle / Durdur' : 'Listen / Stop',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      isPlaying ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                      color: isPlaying ? Colors.orangeAccent : colors.accent,
                      size: 20,
                    ),
                    onPressed: () {
                      HapticService.selectionClick();
                      SoundPoolService.togglePreviewSound(previewKey);
                    },
                  );
                },
              ),
              Switch(value: isEnabled, activeThumbColor: colors.accent, onChanged: onToggle),
            ],
          ),
          if (isEnabled) ...[
            const SizedBox(height: 8),
            _SpiritualReminderTimingWrap(
              colors: colors,
              isTr: isTr,
              minutesBefore: minutesBefore,
              customTime: customTime,
              minutePresets: minutePresets,
              onSelectMinutes: onSelectMinutes,
              onSelectCustomTime: onSelectCustomTime,
            ),
          ],
        ],
      ),
    );
  }
}

class _SpiritualReminderTimingWrap extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final int minutesBefore;
  final String customTime;
  final List<int> minutePresets;
  final ValueChanged<int> onSelectMinutes;
  final ValueChanged<String> onSelectCustomTime;

  const _SpiritualReminderTimingWrap({
    required this.colors,
    required this.isTr,
    required this.minutesBefore,
    required this.customTime,
    required this.minutePresets,
    required this.onSelectMinutes,
    required this.onSelectCustomTime,
  });

  @override
  Widget build(BuildContext context) {
    final hasCustom = customTime.isNotEmpty;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        ...minutePresets.map((mins) {
          final isSelected = customTime.isEmpty && minutesBefore == mins;
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onSelectMinutes(mins),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected ? colors.accent.withValues(alpha: 0.16) : colors.pageBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isSelected ? colors.accent : colors.borderStroke, width: isSelected ? 1.3 : 0.8),
              ),
              child: Text(
                isTr ? '$mins dk önce' : '$mins min before',
                style: TextStyle(fontSize: 11, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? colors.accent : colors.primaryText),
              ),
            ),
          );
        }),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () async {
            HapticService.selectionClick();
            int initHour = 17;
            int initMin = 0;
            if (customTime.contains(':')) {
              final parts = customTime.split(':');
              initHour = int.tryParse(parts[0]) ?? 17;
              initMin = int.tryParse(parts[1]) ?? 0;
            }
            final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: initHour, minute: initMin));
            if (picked != null) {
              onSelectCustomTime('${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: hasCustom ? colors.accent.withValues(alpha: 0.16) : colors.pageBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: hasCustom ? colors.accent : colors.borderStroke, width: hasCustom ? 1.3 : 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule_rounded, size: 13, color: hasCustom ? colors.accent : colors.secondaryTextAlt),
                const SizedBox(width: 4),
                Text(
                  hasCustom ? (isTr ? 'Saat: $customTime' : 'Time: $customTime') : (isTr ? 'Özel Saat' : 'Custom Time'),
                  style: TextStyle(fontSize: 11, fontWeight: hasCustom ? FontWeight.bold : FontWeight.w500, color: hasCustom ? colors.accent : colors.primaryText),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
