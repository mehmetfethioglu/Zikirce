import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'seljuk_guide_header_painter.dart';

class UserGuideHeroBanner extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final bool isDark;
  final String versionName;
  final int versionCode;
  final VoidCallback onVersionTap;

  const UserGuideHeroBanner({
    super.key,
    required this.colors,
    required this.isTr,
    required this.isDark,
    required this.versionName,
    required this.versionCode,
    required this.onVersionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.headerBackground, colors.headerGradientEnd],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.accent.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: CustomPaint(
          painter: SeljukGuideHeaderPainter(
            accentColor: colors.accent,
            isDark: isDark,
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeroHeaderRow(
                  colors: colors,
                  isTr: isTr,
                  versionName: versionName,
                  versionCode: versionCode,
                  onVersionTap: onVersionTap,
                ),
                const SizedBox(height: 14),
                _HeroStatsRow(colors: colors, isTr: isTr),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroHeaderRow extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final String versionName;
  final int versionCode;
  final VoidCallback onVersionTap;

  const _HeroHeaderRow({
    required this.colors,
    required this.isTr,
    required this.versionName,
    required this.versionCode,
    required this.onVersionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.accent.withValues(alpha: 0.4)),
          ),
          alignment: Alignment.center,
          child: Image.asset(
            'assets/images/zikirce_logo.png',
            width: 34,
            height: 34,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => Icon(
              Icons.auto_stories_rounded,
              color: colors.accent,
              size: 26,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    isTr
                        ? 'Zikirce Kapsamlı Rehber'
                        : 'Zikirce Complete Handbook',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: colors.primaryText,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      HapticService.selectionClick();
                      onVersionTap();
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.cardBackground.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colors.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        'v$versionName • Build $versionCode',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: colors.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                isTr
                    ? '4 modlu Mushaf, hilâl uçlu Ok ile Kelime Takibi, 23 eserlik Külliyat, 146 sahih zikir, 5 hafızlık modu ve namaz/kaza sisteminin tüm incelikleri.'
                    : 'Master the 4-mode Mushaf, Crescent Arrow Word Tracking, 23-volume Corpus, 146 Sahih dhikrs, 5 Hifz modes, and smart prayer/Qada tools.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: colors.secondaryTextAlt,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroStatsRow extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const _HeroStatsRow({required this.colors, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _GuideStatPill(
          number: '20',
          label: isTr ? 'Adım Adım Kılavuz' : 'Step-by-Step Guides',
          colors: colors,
        ),
        _GuideStatPill(
          number: '23',
          label: isTr ? 'Külliyat & Tefsir Eseri' : 'Corpus & Tafsir Volumes',
          colors: colors,
        ),
        _GuideStatPill(
          number: '146',
          label: isTr ? 'Sahih Zikir & Dua' : 'Authentic Dhikrs & Duas',
          colors: colors,
        ),
        _GuideStatPill(
          number: '9',
          label: isTr ? 'Ana/Kilit Ekran Widget\'ı' : 'Home/Lock Widgets',
          colors: colors,
        ),
      ],
    );
  }
}

class _GuideStatPill extends StatelessWidget {
  final String number;
  final String label;
  final AppThemeColors colors;

  const _GuideStatPill({
    required this.number,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colors.cardBackground.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            number,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: colors.accent,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
