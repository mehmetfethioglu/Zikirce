import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../providers/settings_provider.dart';
import '../widgets/settings_appearance_section.dart';
import '../widgets/settings_ios_list_kit.dart';

/// Tam sayfa Görünüm, Dil, Ekran & Paylaşım Kartları ayarları ekranı.
class SettingsAppearancePage extends ConsumerWidget {
  const SettingsAppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(userSettingsProvider);
    final notifier = ref.read(userSettingsProvider.notifier);

    return SettingsDetailScaffold(
      title: l10n.settingsAppearanceSection,
      children: [
        const SettingsAppearanceSection(),
        const SizedBox(height: 16),
        const SettingsLanguageSection(),
        SettingsSectionLabel(title: l10n.translate('Settings_ScreenSection')),
        SettingsGroupedCard(
          children: [
            SettingsSwitchTile(
              icon: Icons.screen_lock_portrait_rounded,
              iconBgColor: const Color(0xFFFF9500),
              title: l10n.translate('Settings_KeepScreenAwake'),
              subtitle: l10n.translate('Settings_KeepScreenAwakeDesc'),
              value: settings.isKeepScreenAwakeEnabled,
              onChanged: notifier.toggleKeepScreenAwake,
            ),
            SettingsSwitchTile(
              icon: Icons.bolt_rounded,
              iconBgColor: const Color(0xFF5856D6),
              title: l10n.isTurkish
                  ? 'Açılışta Doğrudan Zikirmatik’i Aç'
                  : 'Open Directly on Counter at Startup',
              subtitle: l10n.isTurkish
                  ? 'Uygulama açıldığında minimal özet ekranı yerine doğrudan zikir sayacını açar.'
                  : 'Opens the dhikr counter directly instead of the minimal home overview at launch.',
              value: settings.isStartOnZikirEnabled,
              onChanged: notifier.toggleStartOnZikir,
            ),
            SettingsSwitchTile(
              icon: Icons.auto_awesome_rounded,
              iconBgColor: const Color(0xFFAF52DE),
              title: l10n.translate('Settings_ShareCardsSection'),
              subtitle: l10n.isTurkish
                  ? 'Hedef ve zikir tamamlandığında panoda bildirim baloncuğu ve manevi paylaşım kartlarını göster.'
                  : 'Show notification reminder badge and spiritual share cards on dashboard upon milestone completion.',
              value: settings.isShareCardsEnabled,
              onChanged: notifier.toggleShareCards,
            ),
          ],
        ),
      ],
    );
  }
}
