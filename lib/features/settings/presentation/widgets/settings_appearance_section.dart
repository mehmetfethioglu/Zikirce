import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../gamification/models/user_rank.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../providers/settings_provider.dart';
import 'settings_common_widgets.dart';

class SettingsLanguageSection extends ConsumerWidget {
  const SettingsLanguageSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final settingsNotifier = ref.read(userSettingsProvider.notifier);
    // Watch selectedLanguage to rebuild cleanly when language changes
    final lang = ref.watch(userSettingsProvider.select((s) => s.selectedLanguage));
    final isTr = lang == 'tr' || l10n.isTurkish;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCategoryHeader(title: l10n.settingsLanguageTitle, textColor: colors.primaryText),
        Row(
          children: [
            Expanded(
              child: SettingsSelectionCard(
                title: 'Türkçe',
                flag: '🇹🇷',
                isSelected: isTr,
                colors: colors,
                onTap: () => settingsNotifier.setSelectedLanguage('tr'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SettingsSelectionCard(
                title: 'English',
                flag: '🇬🇧',
                isSelected: !isTr,
                colors: colors,
                onTap: () => settingsNotifier.setSelectedLanguage('en'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class SettingsAppearanceSection extends ConsumerWidget {
  const SettingsAppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final activeThemeKey = ref.watch(themeNotifierProvider);
    final lightSubTheme = ref.watch(lightSubThemeProvider);
    final unlockedBirdsAsync = ref.watch(unlockedBirdsProvider);
    final selectedBirdItem = ref.watch(selectedBirdItemProvider);
    final settingsNotifier = ref.read(userSettingsProvider.notifier);

    final defaultBirdName = l10n.isTurkish ? 'Yeni Başlayan' : 'Novice Bird';
    final unlockedBirds = unlockedBirdsAsync.valueOrNull ??
        [BirdSelectionItem(name: defaultBirdName, fileName: 'assets/animations/yeni_bird.json', badge: '🐣')];
    final birdDisplayNames = unlockedBirds.map((b) => b.displayName).toList();
    final currentBirdValue = birdDisplayNames.contains(selectedBirdItem.displayName)
        ? selectedBirdItem.displayName
        : (birdDisplayNames.isNotEmpty ? birdDisplayNames.first : '🐣 $defaultBirdName');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCategoryHeader(title: l10n.settingsAppearanceSection, textColor: colors.primaryText),
        SettingsContainerCard(
          colors: colors,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsThemeSelection,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: colors.primaryText),
              ),
              Text(
                l10n.settingsThemeDesc,
                style: TextStyle(fontSize: 10.5, color: colors.secondaryTextAlt),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SettingsThemeOptionCard(
                      title: l10n.settingsThemeSystem,
                      icon: '⚙️',
                      isSelected: activeThemeKey == AppThemeKeys.system,
                      colors: colors,
                      onTap: () => ref.read(themeNotifierProvider.notifier).setTheme(AppThemeKeys.system),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SettingsThemeOptionCard(
                      title: l10n.settingsThemeLight,
                      icon: '☀️',
                      isSelected: activeThemeKey == AppThemeKeys.greenLight || activeThemeKey == AppThemeKeys.creamLight,
                      colors: colors,
                      onTap: () {
                        final sub = ref.read(themeNotifierProvider.notifier).lightSubTheme;
                        ref.read(themeNotifierProvider.notifier).setTheme(sub);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SettingsThemeOptionCard(
                      title: l10n.settingsThemeDark,
                      icon: '🌙',
                      isSelected: activeThemeKey == AppThemeKeys.dark,
                      colors: colors,
                      onTap: () => ref.read(themeNotifierProvider.notifier).setTheme(AppThemeKeys.dark),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SettingsThemeOptionCard(
                      title: l10n.settingsThemeBlack,
                      icon: '⬛',
                      isSelected: activeThemeKey == AppThemeKeys.oledBlack,
                      colors: colors,
                      onTap: () => ref.read(themeNotifierProvider.notifier).setTheme(AppThemeKeys.oledBlack),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SettingsThemeOptionCard(
                      title: l10n.settingsThemeHighContrast,
                      icon: '⚡',
                      isSelected: activeThemeKey == AppThemeKeys.highContrast,
                      colors: colors,
                      onTap: () => ref.read(themeNotifierProvider.notifier).setTheme(AppThemeKeys.highContrast),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (activeThemeKey == AppThemeKeys.system ||
                  activeThemeKey == AppThemeKeys.greenLight ||
                  activeThemeKey == AppThemeKeys.creamLight) ...[
                SettingsDropdownRow(
                  title: l10n.settingsLightThemeStyle,
                  subtitle: l10n.settingsLightThemeStyleDesc,
                  value: lightSubTheme == AppThemeKeys.creamLight
                      ? l10n.settingsStyleClassicCream
                      : l10n.settingsStyleGreenMint,
                  items: [l10n.settingsStyleGreenMint, l10n.settingsStyleClassicCream],
                  colors: colors,
                  onChanged: (val) {
                    if (val == l10n.settingsStyleClassicCream || val == 'Açık Krem') {
                      ref.read(themeNotifierProvider.notifier).setLightSubTheme(AppThemeKeys.creamLight);
                    } else {
                      ref.read(themeNotifierProvider.notifier).setLightSubTheme(AppThemeKeys.greenLight);
                    }
                  },
                ),
                const SizedBox(height: 14),
              ],
              SettingsDropdownRow(
                title: l10n.settingsBirdSelection,
                subtitle: l10n.settingsBirdSelectionDesc,
                value: currentBirdValue,
                items: birdDisplayNames.isNotEmpty ? birdDisplayNames : [currentBirdValue],
                colors: colors,
                onChanged: (val) {
                  if (val != null) {
                    final chosen = unlockedBirds.firstWhere(
                      (b) => b.displayName == val,
                      orElse: () => unlockedBirds.first,
                    );
                    ref.read(selectedBirdItemProvider.notifier).selectBird(chosen);
                    settingsNotifier.setSelectedBirdAvatar(val);
                  }
                },
              ),
            ],
          ),
        ),
        if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) ...[
          const SizedBox(height: 18),
          const _DesktopInputPreferencesCard(),
        ],
      ],
    );
  }
}

class _DesktopInputPreferencesCard extends ConsumerWidget {
  const _DesktopInputPreferencesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final settingsNotifier = ref.read(userSettingsProvider.notifier);
    final desktop = ref.watch(
      userSettingsProvider.select(
        (s) => (
          mouseWheel: s.desktopMouseWheelEnabled,
          fullClick: s.desktopFullScreenClickEnabled,
          spaceKey: s.desktopSpaceKeyEnabled,
          enterKey: s.desktopEnterKeyEnabled,
          arrowKeys: s.desktopArrowKeysEnabled,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCategoryHeader(
          title: l10n.translate('Settings_DesktopInputSection'),
          textColor: colors.primaryText,
        ),
        SettingsContainerCard(
          colors: colors,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DesktopToggleRow(
                title: l10n.isTurkish ? '🖱️ Fare Tekerleği ile Zikir' : '🖱️ Mouse Wheel Dhikr',
                subtitle: l10n.isTurkish
                    ? 'Tekerleği aşağı veya yukarı çevirerek zikri artırın'
                    : 'Increment dhikr by scrolling mouse wheel up/down',
                value: desktop.mouseWheel,
                colors: colors,
                onToggle: settingsNotifier.toggleDesktopMouseWheel,
              ),
              const Divider(height: 20),
              _DesktopToggleRow(
                title: l10n.isTurkish ? '👆 Boş Alana Tıklayarak Zikir' : '👆 Full Window Click Dhikr',
                subtitle: l10n.isTurkish
                    ? 'Pencerenin herhangi bir boş alanına tıklayarak zikir çekin'
                    : 'Click anywhere on the window to count dhikr',
                value: desktop.fullClick,
                colors: colors,
                onToggle: settingsNotifier.toggleDesktopFullScreenClick,
              ),
              const Divider(height: 20),
              _DesktopToggleRow(
                title: l10n.isTurkish ? '␣ Boşluk (Space) Tuşu ile Zikir' : '␣ Spacebar Key Dhikr',
                subtitle: l10n.isTurkish
                    ? 'Klavyede Boşluk (Space) tuşuna basarak zikir çekin'
                    : 'Press Space key to increment counter',
                value: desktop.spaceKey,
                colors: colors,
                onToggle: settingsNotifier.toggleDesktopSpaceKey,
              ),
              const Divider(height: 20),
              _DesktopToggleRow(
                title: l10n.isTurkish ? '↵ Enter Tuşu ile Zikir' : '↵ Enter Key Dhikr',
                subtitle: l10n.isTurkish
                    ? 'Klavyede Enter tuşuna basarak zikir çekin'
                    : 'Press Enter key to increment counter',
                value: desktop.enterKey,
                colors: colors,
                onToggle: settingsNotifier.toggleDesktopEnterKey,
              ),
              const Divider(height: 20),
              _DesktopToggleRow(
                title: l10n.isTurkish ? '⇅ Yön Tuşları (Yukarı/Aşağı Ok)' : '⇅ Arrow Keys (Up/Down)',
                subtitle: l10n.isTurkish
                    ? 'Yukarı veya aşağı ok tuşuna basarak zikir çekin'
                    : 'Press arrow up/down keys to increment counter',
                value: desktop.arrowKeys,
                colors: colors,
                onToggle: settingsNotifier.toggleDesktopArrowKeys,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DesktopToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final AppThemeColors colors;
  final VoidCallback onToggle;

  const _DesktopToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.colors,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: colors.primaryText)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 10.5, color: colors.secondaryTextAlt)),
            ],
          ),
        ),
        Switch(
          value: value,
          activeTrackColor: colors.accent,
          onChanged: (_) => onToggle(),
        ),
      ],
    );
  }
}
