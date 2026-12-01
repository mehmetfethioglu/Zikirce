import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../providers/settings_provider.dart';
import 'settings_ios_list_kit.dart';

/// Mukabele ve Talim için kelime takip modu seçimi (İşaretleme vs Ok ile takip).
class SettingsWordTrackingCard extends ConsumerWidget {
  const SettingsWordTrackingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final mode =
        ref.watch(userSettingsProvider.select((s) => s.wordTrackingMode));
    final activeFontFamily = ref.watch(quranFontFamilyProvider);
    final notifier = ref.read(userSettingsProvider.notifier);

    return SettingsGroupedCard(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.isTurkish
              ? 'Kelime Takip Sistemi (Mukabele & Talim)'
              : 'Word Tracking System (Mukabele & Talim)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          l10n.isTurkish
              ? 'Sesli tilavet sırasında okunan kelimenin nasıl takip edileceğini seçin'
              : 'Choose how the active word is tracked during audio recitation',
          style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _TrackingModeTile(
                isSelected: mode != 'arrow',
                icon: Icons.auto_fix_high_rounded,
                title: l10n.isTurkish ? 'Kelime İşaretleme' : 'Word Highlight',
                desc: l10n.isTurkish
                    ? 'Okunan kelimeyi renkli kutu içinde vurgular'
                    : 'Highlights active word inside a colored pill',
                preview: _HighlightPreviewPill(fontFamily: activeFontFamily),
                colors: colors,
                onTap: () => notifier.setWordTrackingMode('highlight'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TrackingModeTile(
                isSelected: mode == 'arrow',
                icon: Icons.navigation_rounded,
                title: l10n.isTurkish ? 'Ok ile Takip' : 'Arrow Pointer',
                desc: l10n.isTurkish
                    ? 'Okunan kelimenin altında takip oku gösterir'
                    : 'Points active word with synchronized arrow',
                preview: _ArrowPreviewPill(fontFamily: activeFontFamily),
                colors: colors,
                onTap: () => notifier.setWordTrackingMode('arrow'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HighlightPreviewPill extends StatelessWidget {
  final String fontFamily;

  const _HighlightPreviewPill({required this.fontFamily});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF00965E),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        QuranWordHighlighter.formatArabicTextForFont('الرَّحْمٰنِ', fontFamily),
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _ArrowPreviewPill extends StatelessWidget {
  final String fontFamily;

  const _ArrowPreviewPill({required this.fontFamily});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          QuranWordHighlighter.formatArabicTextForFont(
            'الرَّحْمٰنِ',
            fontFamily,
          ),
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: 18,
            color: const Color(0xFFE60000),
          ),
        ),
        const Icon(
          Icons.arrow_drop_up_rounded,
          size: 16,
          color: Color(0xFFE60000),
        ),
      ],
    );
  }
}

class _TrackingModeTile extends StatelessWidget {
  final bool isSelected;
  final IconData icon;
  final String title;
  final String desc;
  final Widget preview;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _TrackingModeTile({
    required this.isSelected,
    required this.icon,
    required this.title,
    required this.desc,
    required this.preview,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.accent.withValues(alpha: 0.14)
              : colors.cardBackgroundAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.accent : colors.borderStroke,
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: isSelected ? colors.accent : colors.secondaryTextAlt,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? colors.accent : colors.primaryText,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle_rounded, size: 14, color: colors.accent),
              ],
            ),
            const SizedBox(height: 6),
            Center(child: preview),
            const SizedBox(height: 4),
            Text(
              desc,
              style: TextStyle(fontSize: 10, color: colors.secondaryTextAlt),
            ),
          ],
        ),
      ),
    );
  }
}
