import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../settings/providers/settings_provider.dart';

/// "Namazınızı Kıldınız mı?" takip ve hatırlatma zamanı kartı.
class PrayerKazaQuestionCard extends StatelessWidget {
  final SettingsState settings;
  final SettingsNotifier settingsNotifier;
  final AppThemeColors colors;
  final bool isTr;

  const PrayerKazaQuestionCard({
    super.key,
    required this.settings,
    required this.settingsNotifier,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = settings.kazaQuestionCustomTime.isNotEmpty
        ? (isTr
            ? 'Vakit çıkmadan ${settings.kazaQuestionMinutesBefore} dk önce (Yatsı: ${settings.kazaQuestionCustomTime}) hatırlatır.'
            : 'Reminds ${settings.kazaQuestionMinutesBefore} min before prayer ends (Isha: ${settings.kazaQuestionCustomTime}).')
        : (isTr
            ? 'Vakit çıkmadan ${settings.kazaQuestionMinutesBefore} dakika önce hatırlatır ve kaza takibini kolaylaştırır.'
            : 'Reminds ${settings.kazaQuestionMinutesBefore} minutes before prayer ends to facilitate tracking.');

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Text('🕌', style: TextStyle(fontSize: 20)),
            title: Text(
              isTr ? 'Namazınızı Kıldınız mı?' : 'Did you pray?',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
            ),
            value: settings.isKazaQuestionEnabled,
            activeThumbColor: colors.accent,
            onChanged: (val) {
              HapticService.selectionClick();
              settingsNotifier.toggleKazaQuestion(val);
            },
          ),
          if (settings.isKazaQuestionEnabled)
            _KazaTimingPresetsWrap(
              minutesBefore: settings.kazaQuestionMinutesBefore,
              customTime: settings.kazaQuestionCustomTime,
              colors: colors,
              isTr: isTr,
              onSelectMinutes: (mins) {
                HapticService.selectionClick();
                settingsNotifier.setKazaQuestionTiming(minutesBefore: mins);
              },
              onSelectCustomTime: (hhmm) =>
                  settingsNotifier.setKazaQuestionTiming(customTime: hhmm),
            ),
        ],
      ),
    );
  }
}

class _KazaTimingPresetsWrap extends StatelessWidget {
  final int minutesBefore;
  final String customTime;
  final AppThemeColors colors;
  final bool isTr;
  final ValueChanged<int> onSelectMinutes;
  final ValueChanged<String> onSelectCustomTime;

  const _KazaTimingPresetsWrap({
    required this.minutesBefore,
    required this.customTime,
    required this.colors,
    required this.isTr,
    required this.onSelectMinutes,
    required this.onSelectCustomTime,
  });

  @override
  Widget build(BuildContext context) {
    final hasCustom = customTime.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          ...[15, 30, 45, 60].map((mins) {
            final isSelected = minutesBefore == mins;
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelectMinutes(mins),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colors.accent.withValues(alpha: 0.16)
                      : colors.pageBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? colors.accent : colors.borderStroke,
                    width: isSelected ? 1.3 : 0.8,
                  ),
                ),
                child: Text(
                  isTr ? '$mins dk önce' : '$mins min before',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? colors.accent : colors.primaryText,
                  ),
                ),
              ),
            );
          }),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () async {
              HapticService.selectionClick();
              int initH = 22;
              int initM = 0;
              if (customTime.contains(':')) {
                final p = customTime.split(':');
                initH = int.tryParse(p[0]) ?? 22;
                initM = int.tryParse(p[1]) ?? 0;
              }
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: initH, minute: initM),
              );
              if (picked != null) {
                onSelectCustomTime(
                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: hasCustom
                    ? colors.accent.withValues(alpha: 0.16)
                    : colors.pageBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasCustom ? colors.accent : colors.borderStroke,
                  width: hasCustom ? 1.3 : 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: hasCustom ? colors.accent : colors.secondaryTextAlt,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    hasCustom
                        ? (isTr ? 'Yatsı: $customTime' : 'Isha: $customTime')
                        : (isTr ? 'Yatsı Saati' : 'Isha Time'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: hasCustom ? FontWeight.bold : FontWeight.w500,
                      color: hasCustom ? colors.accent : colors.primaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
