import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';

class ZikirArabicPromptArea extends StatelessWidget {
  final Zikir currentZikir;
  final int currentCount;
  final String arabicFont;
  final bool isBoldArabic;
  final Color arabicColor;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final FoldableLayoutInfo layout;
  final bool showTargetChip;
  final VoidCallback onShowDetails;

  const ZikirArabicPromptArea({
    super.key,
    required this.currentZikir,
    required this.currentCount,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.arabicColor,
    required this.colors,
    required this.l10n,
    required this.layout,
    required this.showTargetChip,
    required this.onShowDetails,
  });

  @override
  Widget build(BuildContext context) {
    final hasArabic =
        currentZikir.arabic != null && currentZikir.arabic!.isNotEmpty;
    final arabicSize = layout.isNarrowCoverScreen ? 32.0 : 38.0;

    return Center(
      key: const Key('zikir_arabic_prompt_area'),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: layout.isNarrowCoverScreen ? 16 : 24,
          vertical: 12,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (hasArabic)
              GestureDetector(
                onTap: onShowDetails,
                child: Text(
                  QuranWordHighlighter.formatArabicTextForFont(
                    currentZikir.arabic!,
                    arabicFont,
                  ),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: arabicFont,
                    fontSize: arabicSize,
                    fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
                    color: arabicColor,
                    height: 1.35,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: onShowDetails,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('💡', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      l10n.isTurkish
                          ? 'Açıklama için metne dokunun'
                          : 'Tap text for details',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showTargetChip) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.headerBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${currentZikir.name} • $currentCount / ${currentZikir.target}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.secondaryText,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ZikirLoadingScaffold extends StatelessWidget {
  final List<Zikir> zikirs;
  final ValueChanged<int> onSelectFirst;

  const ZikirLoadingScaffold({
    super.key,
    required this.zikirs,
    required this.onSelectFirst,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: colors.accent),
            const SizedBox(height: 16),
            Text(
              l10n.isTurkish ? 'Zikir yükleniyor...' : 'Loading Dhikr...',
              style: TextStyle(color: colors.primaryText, fontSize: 15),
            ),
            if (zikirs.isNotEmpty) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => onSelectFirst(zikirs.first.id),
                child: Text(
                  l10n.isTurkish
                      ? '${zikirs.first.name} ile Başla'
                      : 'Start with ${zikirs.first.name}',
                  style: TextStyle(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ZikirErrorRecoveryScaffold extends StatelessWidget {
  final Object error;
  final VoidCallback onReload;

  const ZikirErrorRecoveryScaffold({
    super.key,
    required this.error,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh_rounded, color: colors.accent, size: 48),
              const SizedBox(height: 12),
              Text(
                l10n.isTurkish
                    ? 'Zikir Sayacı Hazırlanıyor'
                    : 'Preparing Dhikr Counter',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onReload,
                child: Text(l10n.isTurkish ? 'Yenile' : 'Reload'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
