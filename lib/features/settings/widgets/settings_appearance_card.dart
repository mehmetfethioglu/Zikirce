import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/l10n/tahrir_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_provider.dart';
import '../../subscription/presentation/providers/subscription_provider.dart';
import '../../subscription/presentation/widgets/tahrir_pro_sheet.dart';

/// Atomic Settings card for page theme swatches, language, typography, and bionic focus.
class SettingsAppearanceCard extends StatelessWidget {
  const SettingsAppearanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ThemePresetSection(),
            Divider(height: 1),
            _LanguageTile(),
            Divider(height: 1),
            _TypographySection(),
          ],
        ),
      ),
    );
  }
}

class _ThemePresetSection extends ConsumerWidget {
  const _ThemePresetSection();

  static String _themePresetLabel(TahrirThemePreset preset) => switch (preset) {
        TahrirThemePreset.parchment => 'Parşömen',
        TahrirThemePreset.paperWhite => 'Kağıt Beyazı',
        TahrirThemePreset.amoled => 'Gece (AMOLED)',
        TahrirThemePreset.sapphire => 'Safir Gece',
        TahrirThemePreset.forest => 'Zeytin Yeşili',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final preset = ref.watch(readerThemeProvider.select((s) => s.preset));
    final isPro = ref.watch(subscriptionProvider.select((s) => s.isPro));
    final notifier = ref.read(readerThemeProvider.notifier);

    void selectPreset(TahrirThemePreset target) {
      if (!isPro) {
        TahrirProSheet.show(context);
        return;
      }
      notifier.setPreset(target);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.palette_outlined,
                      size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Text('Sayfa Teması',
                      style: GoogleFonts.inter(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
              Text(
                _themePresetLabel(preset),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ThemeSwatchOption(
                label: 'Parşömen',
                bg: AppColors.parchmentBg,
                border: AppColors.parchmentBorder,
                isSelected: preset == TahrirThemePreset.parchment,
                onTap: () => selectPreset(TahrirThemePreset.parchment),
              ),
              _ThemeSwatchOption(
                label: 'Kağıt',
                bg: AppColors.paperBg,
                border: AppColors.paperBorder,
                isSelected: preset == TahrirThemePreset.paperWhite,
                onTap: () => selectPreset(TahrirThemePreset.paperWhite),
              ),
              _ThemeSwatchOption(
                label: 'AMOLED',
                bg: AppColors.amoledBg,
                border: AppColors.amoledBorder,
                isSelected: preset == TahrirThemePreset.amoled,
                onTap: () => selectPreset(TahrirThemePreset.amoled),
              ),
              _ThemeSwatchOption(
                label: 'Safir',
                bg: AppColors.sapphireBg,
                border: AppColors.sapphireBorder,
                isSelected: preset == TahrirThemePreset.sapphire,
                onTap: () => selectPreset(TahrirThemePreset.sapphire),
              ),
              _ThemeSwatchOption(
                label: 'Zeytin',
                bg: AppColors.forestBg,
                border: AppColors.forestBorder,
                isSelected: preset == TahrirThemePreset.forest,
                onTap: () => selectPreset(TahrirThemePreset.forest),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LanguageTile extends ConsumerWidget {
  const _LanguageTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = TahrirLocalizations.of(context);
    final selectedLocale = ref.watch(appLocaleProvider);

    return ListTile(
      leading: Icon(Icons.language_rounded, color: theme.colorScheme.primary),
      title: Text(
        l10n.languageTitle,
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      trailing: DropdownButton<String>(
        value: selectedLocale?.languageCode ?? 'system',
        underline: const SizedBox(),
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
        items: [
          DropdownMenuItem(value: 'system', child: Text(l10n.languageSystem)),
          DropdownMenuItem(value: 'tr', child: Text(l10n.languageTurkish)),
          DropdownMenuItem(value: 'en', child: Text(l10n.languageEnglish)),
        ],
        onChanged: (code) {
          final localeNotifier = ref.read(appLocaleProvider.notifier);
          if (code == 'tr' || code == 'en') {
            localeNotifier.setLocale(Locale(code!));
          } else {
            localeNotifier.setLocale(null);
          }
        },
      ),
    );
  }
}

class _TypographySection extends ConsumerWidget {
  const _TypographySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fontFamily = ref.watch(readerThemeProvider.select((s) => s.fontFamily));
    final fontSize = ref.watch(readerThemeProvider.select((s) => s.fontSize));
    final bionicEnabled =
        ref.watch(readerThemeProvider.select((s) => s.bionicReadingEnabled));
    final isPro = ref.watch(subscriptionProvider.select((s) => s.isPro));
    final notifier = ref.read(readerThemeProvider.notifier);

    void guardPro(VoidCallback action) {
      if (!isPro) {
        TahrirProSheet.show(context);
        return;
      }
      action();
    }

    return Column(
      children: [
        ListTile(
          leading: Icon(Icons.font_download_outlined,
              color: theme.colorScheme.primary),
          title: Text('Yazı Tipi',
              style: GoogleFonts.inter(
                  fontSize: 14, fontWeight: FontWeight.w600)),
          trailing: DropdownButton<TahrirFontFamily>(
            value: fontFamily,
            underline: const SizedBox(),
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
            items: TahrirFontFamily.values
                .map((f) => DropdownMenuItem(value: f, child: Text(f.displayName)))
                .toList(),
            onChanged: (f) => guardPro(() {
              if (f != null) notifier.setFontFamily(f);
            }),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          leading: Icon(Icons.format_size_rounded,
              color: theme.colorScheme.primary),
          title: Text('Metin Boyutu',
              style: GoogleFonts.inter(
                  fontSize: 14, fontWeight: FontWeight.w600)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: () => guardPro(() => notifier.setFontSize(fontSize - 1)),
              ),
              Text(
                '${fontSize.toInt()} pt',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: () => guardPro(() => notifier.setFontSize(fontSize + 1)),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        SwitchListTile.adaptive(
          secondary: Icon(Icons.bolt_outlined, color: theme.colorScheme.primary),
          title: Text('Biyonik Hızlı Odak Modu',
              style: GoogleFonts.inter(
                  fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: Text(
            'Kelimelerin ilk hecelerini vurgulayarak göz takibini hızlandırır',
            style: GoogleFonts.inter(fontSize: 12),
          ),
          value: bionicEnabled,
          onChanged: (_) => guardPro(notifier.toggleBionicReading),
        ),
      ],
    );
  }
}

class _ThemeSwatchOption extends StatelessWidget {
  final String label;
  final Color bg;
  final Color border;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeSwatchOption({
    required this.label,
    required this.bg,
    required this.border,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? theme.colorScheme.primary : border,
                width: isSelected ? 2.5 : 1.2,
              ),
            ),
            child: isSelected
                ? Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: bg.computeLuminance() > 0.5
                        ? Colors.black87
                        : Colors.white,
                  )
                : null,
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
