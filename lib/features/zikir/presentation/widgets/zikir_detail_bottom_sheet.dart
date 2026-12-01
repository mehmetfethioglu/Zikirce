import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/zikir_seed_data.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/zikir_providers.dart';

void showZikirDetailBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String name,
  required String? arabic,
  required String category,
}) {
  final isFocusMode = ref.read(isZikirFocusModeProvider);
  final isDark = Theme.of(context).brightness == Brightness.dark || isFocusMode;
  final virtue = ZikirSeedData.getVirtueForZikir(name, arabic: arabic);
  final arabicFont = ref.read(arabicFontFamilyProvider);
  final isBoldArabic = ref.read(isBoldArabicProvider);

  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ZikirDetailSheetBody(
      name: name,
      arabic: arabic,
      category: category,
      virtue: virtue,
      arabicFont: arabicFont,
      isBoldArabic: isBoldArabic,
      isDark: isDark,
    ),
  );
}

class _ZikirDetailSheetBody extends StatelessWidget {
  final String name;
  final String? arabic;
  final String category;
  final String? virtue;
  final String arabicFont;
  final bool isBoldArabic;
  final bool isDark;

  const _ZikirDetailSheetBody({
    required this.name,
    required this.arabic,
    required this.category,
    required this.virtue,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F1A17) : colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  color: colors.secondaryTextAlt,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Flexible(
              child: _ZikirDetailScrollContent(
                arabic: arabic,
                category: category,
                virtue: virtue,
                arabicFont: arabicFont,
                isBoldArabic: isBoldArabic,
                colors: colors,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZikirDetailScrollContent extends StatelessWidget {
  final String? arabic;
  final String category;
  final String? virtue;
  final String arabicFont;
  final bool isBoldArabic;
  final AppThemeColors colors;

  const _ZikirDetailScrollContent({
    required this.arabic,
    required this.category,
    required this.virtue,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.colors,
  });

  String _resolveSectionTitle(AppLocalizations l10n) {
    final lowerCat = category.toLowerCase();
    final isDuaCat = lowerCat.contains('dua') || lowerCat.contains('prayer');
    final isEsmaCat = lowerCat.contains('esma') || lowerCat.contains('asma');
    if (l10n.isTurkish) {
      if (isDuaCat) return 'Âyet Meâli & Kaynak:';
      if (isEsmaCat) return 'İsmin Mânâsı & Sahih Hadis-i Şerif:';
      return 'Sahih Hadis-i Şerif & Fazileti:';
    }
    if (isDuaCat) return 'Verse Meaning & Source:';
    if (isEsmaCat) return 'Meaning & Authentic Hadith:';
    return 'Authentic Hadith & Virtues:';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (arabic != null && arabic!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.cardBackgroundAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.borderStroke.withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                QuranWordHighlighter.formatArabicTextForFont(arabic!, arabicFont),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: arabicFont,
                  fontSize: 28,
                  fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
                  color: colors.zikirArabicColor,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            '${l10n.isTurkish ? "Kategori" : "Category"}: $category',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 8),
          if (virtue != null && virtue!.isNotEmpty) ...[
            Text(
              _resolveSectionTitle(l10n),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: colors.accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              virtue!,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: colors.secondaryTextAlt,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
