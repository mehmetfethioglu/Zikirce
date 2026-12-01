import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/settings_provider.dart';
import 'settings_common_widgets.dart';

class SettingsSoundSection extends ConsumerWidget {
  const SettingsSoundSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final settingsNotifier = ref.read(userSettingsProvider.notifier);
    final sounds = ref.watch(
      userSettingsProvider.select(
        (s) => (
          dhikr: s.selectedDhikrSound,
          prayer: s.selectedPrayerSound,
          reminder: s.selectedReminderSound,
          congratulation: s.selectedCongratulationSound,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCategoryHeader(title: l10n.settingsSoundSettingsSection, textColor: colors.primaryText),
        SettingsContainerCard(
          colors: colors,
          child: Column(
            children: [
              SettingsDropdownRow(
                title: l10n.settingsDhikrSound,
                subtitle: l10n.translate('Settings_DhikrSoundDesc'),
                value: getSoundDisplayName(sounds.dhikr, l10n),
                items: [
                  l10n.settingsSoundNightingale,
                  l10n.settingsSoundDove,
                  l10n.settingsSoundDefaultClick,
                  l10n.isTurkish ? 'Sessiz' : 'Silent',
                ],
                colors: colors,
                onChanged: (val) {
                  if (val != null) {
                    final rawName = soundDisplayToRaw(val);
                    settingsNotifier.setSelectedDhikrSound(rawName);
                    SoundPoolService.playSoundByName(rawName);
                  }
                },
              ),
              const Divider(height: 20),
              SettingsDropdownRow(
                title: l10n.settingsPrayerSound,
                subtitle: l10n.translate('Settings_PrayerSoundDesc'),
                value: getSoundDisplayName(sounds.prayer, l10n),
                items: [
                  l10n.isTurkish ? 'Ezan Sesi' : 'Adhan Sound',
                  l10n.isTurkish ? 'Salâ Sesi' : 'Sala Sound',
                  l10n.isTurkish ? 'Feraciye Duası' : 'Feraciye Prayer',
                  l10n.settingsSoundDove,
                  l10n.settingsSoundNightingale,
                  l10n.settingsSoundDefaultClick,
                  l10n.isTurkish ? 'Sessiz' : 'Silent',
                ],
                colors: colors,
                onChanged: (val) {
                  if (val != null) {
                    final rawName = soundDisplayToRaw(val);
                    settingsNotifier.setSelectedPrayerSound(rawName);
                    SoundPoolService.playSoundByName(rawName);
                  }
                },
              ),
              const Divider(height: 20),
              SettingsDropdownRow(
                title: l10n.settingsReminderSound,
                subtitle: l10n.translate('Settings_ReminderSoundDesc'),
                value: getSoundDisplayName(sounds.reminder, l10n),
                items: [
                  l10n.settingsSoundNightingale,
                  l10n.settingsSoundDove,
                  l10n.isTurkish ? 'Ezan Sesi' : 'Adhan Sound',
                  l10n.isTurkish ? 'Salâ Sesi' : 'Sala Sound',
                  l10n.isTurkish ? 'Feraciye Duası' : 'Feraciye Prayer',
                  l10n.settingsSoundDefaultClick,
                ],
                colors: colors,
                onChanged: (val) {
                  if (val != null) {
                    final rawName = soundDisplayToRaw(val);
                    settingsNotifier.setSelectedReminderSound(rawName);
                    SoundPoolService.playSoundByName(rawName);
                  }
                },
              ),
              const Divider(height: 20),
              SettingsDropdownRow(
                title: l10n.settingsCongratulationSound,
                subtitle: l10n.translate('Settings_CongratulationSoundDesc'),
                value: getSoundDisplayName(sounds.congratulation, l10n),
                items: [
                  l10n.settingsSoundNightingale,
                  l10n.settingsSoundDove,
                  l10n.settingsSoundDefaultClick,
                ],
                colors: colors,
                onChanged: (val) {
                  if (val != null) {
                    final rawName = soundDisplayToRaw(val);
                    settingsNotifier.setSelectedCongratulationSound(rawName);
                    SoundPoolService.playSoundByName(rawName);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
