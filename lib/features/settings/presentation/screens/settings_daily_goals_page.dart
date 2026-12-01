import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/settings_provider.dart';
import '../widgets/settings_editable_goal_counter.dart';
import '../widgets/settings_ios_list_kit.dart';

/// Tam sayfa Günlük Hedefler & Zaruri Hal ayarları ekranı.
class SettingsDailyGoalsPage extends ConsumerWidget {
  const SettingsDailyGoalsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final settings = ref.watch(userSettingsProvider);
    final notifier = ref.read(userSettingsProvider.notifier);

    return SettingsDetailScaffold(
      title: l10n.settingsDailyGoalsSection,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
          child: Text(
            l10n.translate('Onboarding_Slide5Desc'),
            style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
          ),
        ),
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Altın Gün Kriterleri' : 'Golden Day Criteria',
        ),
        _DailyGoalsCriteriaCard(
          settings: settings,
          notifier: notifier,
          colors: colors,
          l10n: l10n,
        ),
        SettingsSectionLabel(
          title:
              l10n.isTurkish ? 'Özel Durum Koruması' : 'Excused Mode Protection',
        ),
        SettingsGroupedCard(
          children: [
            SettingsSwitchTile(
              icon: Icons.spa_rounded,
              iconBgColor: const Color(0xFFFF2D55),
              title: l10n.isTurkish
                  ? 'Zaruri Hal (Özel Gün) Modu 🌸'
                  : 'Special Days / Excused Mode 🌸',
              subtitle: l10n.isTurkish
                  ? 'Zaruri hallerde namaz ve Kur\'an hedefleri muaf sayılarak Altın Gün serisi korunur.'
                  : 'In excused situations, prayer and Quran goals are excused to protect Golden Day streak.',
              value: settings.isExcusedModeEnabled,
              onChanged: notifier.toggleExcusedMode,
            ),
          ],
        ),
      ],
    );
  }
}

class _DailyGoalsCriteriaCard extends StatelessWidget {
  final SettingsState settings;
  final SettingsNotifier notifier;
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const _DailyGoalsCriteriaCard({
    required this.settings,
    required this.notifier,
    required this.colors,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsGroupedCard(
      children: [
        SettingsSwitchTile(
          icon: Icons.mosque_rounded,
          iconBgColor: const Color(0xFF2E7D32),
          title: l10n.isTurkish ? '5 Vakit Farz Namaz' : '5 Daily Prayers',
          subtitle: l10n.isTurkish
              ? 'Altın gün için 5 vakit farz namazın kılınması esastır.'
              : 'Completing 5 daily prayers is essential for Golden Day.',
          trailingExtra: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              l10n.isTurkish ? 'Zorunlu' : 'Mandatory',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
          ),
          value: true,
          onChanged: null,
        ),
        _GoalCounterTile(
          title: l10n.settingsZikirGoal,
          count: settings.dailyZikirGoal,
          isEnabled: settings.isDailyZikirGoalEnabled,
          min: 1,
          max: 100000,
          colors: colors,
          onToggle: notifier.toggleDailyZikirGoal,
          onMinus: () => notifier.setDailyZikirGoal(
            (settings.dailyZikirGoal - 10).clamp(1, 100000),
          ),
          onPlus: () => notifier.setDailyZikirGoal(
            (settings.dailyZikirGoal + 10).clamp(1, 100000),
          ),
          onValueChanged: (v) => notifier.setDailyZikirGoal(v.clamp(1, 100000)),
        ),
        _GoalCounterTile(
          title: l10n.settingsQuranGoal,
          count: settings.dailyQuranGoal,
          isEnabled: settings.isDailyQuranGoalEnabled,
          min: 1,
          max: 604,
          colors: colors,
          onToggle: notifier.toggleDailyQuranGoal,
          onMinus: () => notifier
              .setDailyQuranGoal((settings.dailyQuranGoal - 1).clamp(1, 604)),
          onPlus: () => notifier
              .setDailyQuranGoal((settings.dailyQuranGoal + 1).clamp(1, 604)),
          onValueChanged: (v) => notifier.setDailyQuranGoal(v.clamp(1, 604)),
        ),
        SettingsSwitchTile(
          icon: Icons.repeat_rounded,
          iconBgColor: const Color(0xFF5856D6),
          title: l10n.settingsHafizlikGoal,
          value: settings.isHafizlikRepeatGoalEnabled,
          onChanged: notifier.toggleHafizlikRepeatGoal,
        ),
        _GoalCounterTile(
          title: l10n.settingsKazaGoal,
          count: settings.dailyKazaGoal,
          isEnabled: settings.isDailyKazaGoalEnabled,
          min: 1,
          max: 500,
          colors: colors,
          onToggle: notifier.toggleDailyKazaGoal,
          onMinus: () => notifier
              .setDailyKazaGoal((settings.dailyKazaGoal - 1).clamp(1, 500)),
          onPlus: () => notifier
              .setDailyKazaGoal((settings.dailyKazaGoal + 1).clamp(1, 500)),
          onValueChanged: (v) => notifier.setDailyKazaGoal(v.clamp(1, 500)),
        ),
      ],
    );
  }
}

class _GoalCounterTile extends StatelessWidget {
  final String title;
  final int count;
  final bool isEnabled;
  final int min;
  final int max;
  final AppThemeColors colors;
  final ValueChanged<bool> onToggle;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<int> onValueChanged;

  const _GoalCounterTile({
    required this.title,
    required this.count,
    required this.isEnabled,
    required this.min,
    required this.max,
    required this.colors,
    required this.onToggle,
    required this.onMinus,
    required this.onPlus,
    required this.onValueChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              Switch(
                value: isEnabled,
                activeTrackColor: colors.accent,
                onChanged: onToggle,
              ),
            ],
          ),
          if (isEnabled)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SettingsEditableGoalCounter(
                    count: count,
                    min: min,
                    max: max,
                    onMinus: onMinus,
                    onPlus: onPlus,
                    onValueChanged: onValueChanged,
                    colors: colors,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
