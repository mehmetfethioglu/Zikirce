import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/spiritual_calendar_providers.dart';

/// Dini günler, Sahur/İftar bildirimleri ve ±1 gün Hicri takvim ofset ayar bölümü.
class PrayerSeasonalNotificationSection extends ConsumerWidget {
  const PrayerSeasonalNotificationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final prefs = ref.watch(spiritualSeasonProvider);
    final notifier = ref.read(spiritualSeasonProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isTr
                ? 'DİNİ GÜNLER, RAMAZAN & HİCRİ TAKVİM'
                : 'SACRED DAYS, RAMADAN & HIJRI CALENDAR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: colors.secondaryTextAlt,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            value: prefs.isReligiousDayRemindersEnabled,
            contentPadding: EdgeInsets.zero,
            activeTrackColor: colors.accent,
            title: Text(
              isTr ? 'Kandil & Dini Gün Hatırlatıcı' : 'Sacred Day Reminders',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
            subtitle: Text(
              isTr
                  ? '1 gün önce akşam ve aynı gün sabah bildirir'
                  : 'Notifies the evening prior and morning of the occasion',
              style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt),
            ),
            onChanged: (val) {
              HapticService.selectionClick();
              notifier.updateSeasonalNotifications(
                religiousDaysEnabled: val,
                isTurkish: isTr,
              );
            },
          ),
          const Divider(height: 1),
          _SeasonalTimingRow(
            title: isTr ? 'Sahur / İmsak Uyarısı' : 'Suhoor Reminder',
            enabled: prefs.isSahurReminderEnabled,
            selectedMinutes: prefs.sahurMinutesBefore,
            presets: const [30, 45, 60],
            isTr: isTr,
            colors: colors,
            onToggle: (val) => notifier.updateSeasonalNotifications(
              sahurEnabled: val,
              isTurkish: isTr,
            ),
            onSelectMinutes: (m) => notifier.updateSeasonalNotifications(
              sahurMinutesBefore: m,
              isTurkish: isTr,
            ),
          ),
          const Divider(height: 1),
          _SeasonalTimingRow(
            title: isTr ? 'İftar Öncesi Hatırlatma' : 'Iftar Reminder',
            enabled: prefs.isIftarReminderEnabled,
            selectedMinutes: prefs.iftarMinutesBefore,
            presets: const [15, 30, 45],
            isTr: isTr,
            colors: colors,
            onToggle: (val) => notifier.updateSeasonalNotifications(
              iftarEnabled: val,
              isTurkish: isTr,
            ),
            onSelectMinutes: (m) => notifier.updateSeasonalNotifications(
              iftarMinutesBefore: m,
              isTurkish: isTr,
            ),
          ),
          const Divider(height: 16),
          _HijriOffsetSelector(
            selectedOffset: prefs.hijriOffsetDays,
            isTr: isTr,
            colors: colors,
            onSelect: notifier.setHijriOffset,
          ),
        ],
      ),
    );
  }
}

class _HijriOffsetSelector extends StatelessWidget {
  final int selectedOffset;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<int> onSelect;

  const _HijriOffsetSelector({
    required this.selectedOffset,
    required this.isTr,
    required this.colors,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTr
              ? 'Hicri Takvim Düzeltmesi (Yurt Dışı / Hilal)'
              : 'Hijri Date Offset (-1 / Diyanet / +1)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final opt in const [
              (val: -1, tr: '-1 Gün', en: '-1 Day'),
              (val: 0, tr: 'Diyanet (0)', en: 'Standard (0)'),
              (val: 1, tr: '+1 Gün', en: '+1 Day'),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Text(isTr ? opt.tr : opt.en),
                    selected: selectedOffset == opt.val,
                    selectedColor: colors.accent,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: selectedOffset == opt.val
                          ? Colors.white
                          : colors.primaryText,
                    ),
                    onSelected: (_) {
                      HapticService.selectionClick();
                      onSelect(opt.val);
                    },
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SeasonalTimingRow extends StatelessWidget {
  final String title;
  final bool enabled;
  final int selectedMinutes;
  final List<int> presets;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onSelectMinutes;

  const _SeasonalTimingRow({
    required this.title,
    required this.enabled,
    required this.selectedMinutes,
    required this.presets,
    required this.isTr,
    required this.colors,
    required this.onToggle,
    required this.onSelectMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          value: enabled,
          contentPadding: EdgeInsets.zero,
          activeTrackColor: colors.accent,
          title: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: colors.primaryText,
            ),
          ),
          onChanged: (v) {
            HapticService.selectionClick();
            onToggle(v);
          },
        ),
        if (enabled)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 6,
              children: [
                for (final mins in presets)
                  ChoiceChip(
                    label: Text(isTr ? '$mins dk önce' : '$mins min prior'),
                    selected: selectedMinutes == mins,
                    selectedColor: colors.accent,
                    visualDensity: VisualDensity.compact,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      color: selectedMinutes == mins
                          ? Colors.white
                          : colors.primaryText,
                    ),
                    onSelected: (_) {
                      HapticService.selectionClick();
                      onSelectMinutes(mins);
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
