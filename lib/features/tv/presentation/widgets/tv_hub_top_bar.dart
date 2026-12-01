import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/hijri_calendar.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../providers/tv_cast_provider.dart';
import 'tv_cast_action_button.dart';
import 'tv_hub_top_bar_buttons.dart';

/// Zikirce TV ana ekranı tek/iki satırlı duyarlı üst başlık ve kontrol barı.
class TvHubTopBar extends ConsumerWidget {
  final AppThemeColors colors;
  final bool isDark;
  final String themeKey;
  final CloudSyncState syncState;
  final bool isGoogleSignedIn;
  final String googleUserEmail;
  final double maxWidth;
  final bool isCompactWidth;
  final bool useTwoRowTopBar;
  final VoidCallback onExitTvMode;
  final VoidCallback onOpenSurahDialog;
  final VoidCallback onHandleCloudButton;
  final VoidCallback onCycleTheme;

  const TvHubTopBar({
    super.key,
    required this.colors,
    required this.isDark,
    required this.themeKey,
    required this.syncState,
    required this.isGoogleSignedIn,
    required this.googleUserEmail,
    required this.maxWidth,
    required this.isCompactWidth,
    required this.useTwoRowTopBar,
    required this.onExitTvMode,
    required this.onOpenSurahDialog,
    required this.onHandleCloudButton,
    required this.onCycleTheme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hijriStr = HijriDate.fromGregorian(DateTime.now()).format();
    final isCastVisible = !TvModeService.isHardwareTv &&
        ref.watch(tvCastProvider.select((s) => s.isSupported));

    final exitButton = TvHubExitButton(
      isDark: isDark,
      maxWidth: maxWidth,
      isCompact: isCompactWidth,
      onExit: onExitTvMode,
    );
    final surahButton = TvHubSurahListButton(
      colors: colors,
      maxWidth: maxWidth,
      isCompact: isCompactWidth,
      onPressed: onOpenSurahDialog,
    );
    final cloudButton = TvHubCloudSyncButton(
      colors: colors,
      syncState: syncState,
      isGoogleSignedIn: isGoogleSignedIn,
      googleUserEmail: googleUserEmail,
      isCompact: isCompactWidth,
      onPressed: onHandleCloudButton,
    );
    final themeButton = TvHubThemeButton(
      colors: colors,
      themeKey: themeKey,
      isCompact: isCompactWidth,
      onPressed: onCycleTheme,
    );
    final castButton = TvCastPillButton(
      isCompact: isCompactWidth,
      maxWidth: maxWidth,
    );

    return Container(
      padding: isCompactWidth
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(isCompactWidth ? 18 : 22),
        border: Border.all(color: colors.borderStroke, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: useTwoRowTopBar
          ? _TvHubTwoRowTopBarContent(
              colors: colors,
              hijriStr: hijriStr,
              isCastVisible: isCastVisible,
              castButton: castButton,
              surahButton: surahButton,
              cloudButton: cloudButton,
              themeButton: themeButton,
              exitButton: exitButton,
            )
          : _TvHubSingleRowTopBarContent(
              colors: colors,
              hijriStr: hijriStr,
              isCastVisible: isCastVisible,
              castButton: castButton,
              surahButton: surahButton,
              cloudButton: cloudButton,
              themeButton: themeButton,
              exitButton: exitButton,
            ),
    );
  }
}

class _TvHubTwoRowTopBarContent extends StatelessWidget {
  final AppThemeColors colors;
  final String hijriStr;
  final bool isCastVisible;
  final Widget castButton;
  final Widget surahButton;
  final Widget cloudButton;
  final Widget themeButton;
  final Widget exitButton;

  const _TvHubTwoRowTopBarContent({
    required this.colors,
    required this.hijriStr,
    required this.isCastVisible,
    required this.castButton,
    required this.surahButton,
    required this.cloudButton,
    required this.themeButton,
    required this.exitButton,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Image.asset(
                'assets/images/zikirce_logo.png',
                width: 24,
                height: 24,
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.menu_book_rounded, size: 22, color: colors.accent),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Zikirce TV',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: colors.primaryText,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    hijriStr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            exitButton,
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (isCastVisible) castButton,
            surahButton,
            cloudButton,
            themeButton,
          ],
        ),
      ],
    );
  }
}

class _TvHubSingleRowTopBarContent extends StatelessWidget {
  final AppThemeColors colors;
  final String hijriStr;
  final bool isCastVisible;
  final Widget castButton;
  final Widget surahButton;
  final Widget cloudButton;
  final Widget themeButton;
  final Widget exitButton;

  const _TvHubSingleRowTopBarContent({
    required this.colors,
    required this.hijriStr,
    required this.isCastVisible,
    required this.castButton,
    required this.surahButton,
    required this.cloudButton,
    required this.themeButton,
    required this.exitButton,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Image.asset(
            'assets/images/zikirce_logo.png',
            width: 28,
            height: 28,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.menu_book_rounded, size: 24, color: colors.accent),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    'Zikirce TV',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: colors.primaryText,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: QuranStyleArabicText(
                      text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      fontSize: 18,
                      height: 1.6,
                      color: colors.accent,
                      boldOverride: true,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '$hijriStr • Tam Ekran Kur’ân-ı Kerîm Okuma & Kelime Takipli Sesli Mukabele',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryTextAlt,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        if (isCastVisible) ...[castButton, const SizedBox(width: 8)],
        surahButton,
        const SizedBox(width: 8),
        cloudButton,
        const SizedBox(width: 8),
        themeButton,
        const SizedBox(width: 8),
        exitButton,
      ],
    );
  }
}
