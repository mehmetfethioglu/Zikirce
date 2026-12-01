import 'package:flutter/material.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/tv_focusable.dart';
import 'tv_hub_decorations.dart';

/// Zikirce TV ana ekranı Sesli & Kelime Takipli Mukabele hero kartı.
class TvHubMukabeleHeroCard extends StatelessWidget {
  final FocusNode focusNode;
  final AppThemeColors colors;
  final bool isDark;
  final MukabeleSyncState mukabeleSync;
  final int progressPercent;
  final bool useScrollableBody;
  final bool isCompactWidth;
  final bool isCompactTvHeight;
  final VoidCallback onPressed;

  const TvHubMukabeleHeroCard({
    super.key,
    required this.focusNode,
    required this.colors,
    required this.isDark,
    required this.mukabeleSync,
    required this.progressPercent,
    required this.useScrollableBody,
    required this.isCompactWidth,
    required this.isCompactTvHeight,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cardPadding = useScrollableBody ? 18.0 : (isCompactTvHeight ? 20.0 : 26.0);
    final titleSize = isCompactWidth || isCompactTvHeight ? 21.0 : 25.0;
    final subSize = isCompactWidth || isCompactTvHeight ? 16.5 : 19.5;

    return TvFocusable(
      focusNode: focusNode,
      autofocus: true,
      borderRadius: 24,
      onPressed: onPressed,
      child: Container(
        padding: EdgeInsets.all(cardPadding),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF2B231C), Color(0xFF1F1914)]
                : [colors.accent, Color.lerp(colors.accent, const Color(0xFF0E382C), 0.45)!],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: isDark ? 0.28 : 0.24),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: _MukabeleHeroCardInner(
          mukabeleSync: mukabeleSync,
          progressPercent: progressPercent,
          useScrollableBody: useScrollableBody,
          titleSize: titleSize,
          subSize: subSize,
        ),
      ),
    );
  }
}

class _MukabeleHeroCardInner extends StatelessWidget {
  final MukabeleSyncState mukabeleSync;
  final int progressPercent;
  final bool useScrollableBody;
  final double titleSize;
  final double subSize;

  const _MukabeleHeroCardInner({
    required this.mukabeleSync,
    required this.progressPercent,
    required this.useScrollableBody,
    required this.titleSize,
    required this.subSize,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: useScrollableBody ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFD4AF37),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '▶️ SESLİ MUKABELE & HATİM (OK)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1512),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.graphic_eq_rounded, color: Color(0xFFD4AF37), size: 28),
          ],
        ),
        if (useScrollableBody) const SizedBox(height: 12) else const Spacer(),
        Text(
          'Kelime Takipli Sesli Mukabele',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: titleSize,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFFDF8EE),
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Cüz ${mukabeleSync.lastJuz} • Sayfa ${mukabeleSync.lastPage} / 605 • %$progressPercent',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: subSize,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFFFD56B),
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (mukabeleSync.lastPage / 605.0).clamp(0.03, 1.0),
            minHeight: 8,
            backgroundColor: Colors.white.withValues(alpha: 0.18),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFD4AF37)),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Diyanet “Ok ile Takip” kelime vurgusu ve sesli tilâvet ile kaldığınız sayfadan devam edin.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: const Color(0xFFFDF8EE).withValues(alpha: 0.88),
          ),
        ),
      ],
    );
  }
}

/// Zikirce TV ana ekranı Tam Ekran Kur'ân-ı Kerîm (Mushaf & Meâl) hero kartı.
class TvHubMushafHeroCard extends StatelessWidget {
  final FocusNode focusNode;
  final AppThemeColors colors;
  final bool isDark;
  final int effectiveMushafPage;
  final int mushafJuz;
  final int progressPercent;
  final bool useScrollableBody;
  final bool isCompactWidth;
  final bool isCompactTvHeight;
  final bool showMiniIllustration;
  final VoidCallback onPressed;

  const TvHubMushafHeroCard({
    super.key,
    required this.focusNode,
    required this.colors,
    required this.isDark,
    required this.effectiveMushafPage,
    required this.mushafJuz,
    required this.progressPercent,
    required this.useScrollableBody,
    required this.isCompactWidth,
    required this.isCompactTvHeight,
    required this.showMiniIllustration,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cardPadding = useScrollableBody ? 18.0 : (isCompactTvHeight ? 20.0 : 26.0);
    final titleSize = isCompactWidth || isCompactTvHeight ? 21.0 : 24.5;
    final subSize = isCompactWidth || isCompactTvHeight ? 16.5 : 18.5;

    return TvFocusable(
      focusNode: focusNode,
      borderRadius: 24,
      onPressed: onPressed,
      child: Container(
        padding: EdgeInsets.all(cardPadding),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: colors.accent.withValues(alpha: 0.5),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              flex: 6,
              child: _MushafHeroTextColumn(
                colors: colors,
                effectiveMushafPage: effectiveMushafPage,
                mushafJuz: mushafJuz,
                progressPercent: progressPercent,
                useScrollableBody: useScrollableBody,
                titleSize: titleSize,
                subSize: subSize,
              ),
            ),
            if (showMiniIllustration) ...[
              const SizedBox(width: 18),
              SizedBox(
                width: 144,
                height: 176,
                child: MiniMushafSinglePageIllustration(pageNo: effectiveMushafPage),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MushafHeroTextColumn extends StatelessWidget {
  final AppThemeColors colors;
  final int effectiveMushafPage;
  final int mushafJuz;
  final int progressPercent;
  final bool useScrollableBody;
  final double titleSize;
  final double subSize;

  const _MushafHeroTextColumn({
    required this.colors,
    required this.effectiveMushafPage,
    required this.mushafJuz,
    required this.progressPercent,
    required this.useScrollableBody,
    required this.titleSize,
    required this.subSize,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: useScrollableBody ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.accent.withValues(alpha: 0.4)),
          ),
          child: Text(
            '📖 KUR’ÂN-I KERÎM OKUMA (OK)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: colors.accent,
              letterSpacing: 0.3,
            ),
          ),
        ),
        if (useScrollableBody) const SizedBox(height: 12) else const Spacer(),
        Text(
          'Kur’ân-ı Kerîm Mushaf & Meâl',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: titleSize,
            fontWeight: FontWeight.w900,
            color: colors.primaryText,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Cüz $mushafJuz • Sayfa $effectiveMushafPage / 605 • %$progressPercent',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: subSize, fontWeight: FontWeight.w900, color: colors.accent),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (effectiveMushafPage / 605.0).clamp(0.03, 1.0),
            minHeight: 8,
            backgroundColor: colors.borderStroke.withValues(alpha: 0.5),
            valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'TV ekranını dolduran büyük Mushaf hattı, gelişmiş yazı boyutu ayarı ve Türkçe meâl.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: colors.secondaryTextAlt),
        ),
      ],
    );
  }
}
