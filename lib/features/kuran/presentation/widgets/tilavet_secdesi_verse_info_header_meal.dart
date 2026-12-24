import 'package:flutter/material.dart';

import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/tilavet_secdesi_data.dart';

/// Secde âyeti bilgi sayfası için gündüz/gece renk paleti.
class TilavetSecdeInfoPalette {
  final Color sheetBg;
  final Color cardBg;
  final Color innerSurfaceBg;
  final Color borderColor;
  final Color primaryText;
  final Color secondaryText;
  final Color emerald;
  final Color emeraldSoftBg;
  final Color amberGold;
  final Color amberSoftBg;

  const TilavetSecdeInfoPalette({
    required this.sheetBg,
    required this.cardBg,
    required this.innerSurfaceBg,
    required this.borderColor,
    required this.primaryText,
    required this.secondaryText,
    required this.emerald,
    required this.emeraldSoftBg,
    required this.amberGold,
    required this.amberSoftBg,
  });

  factory TilavetSecdeInfoPalette.of(bool isDark) {
    return TilavetSecdeInfoPalette(
      sheetBg: isDark ? const Color(0xFF14181E) : const Color(0xFFFAF8F3),
      cardBg: isDark ? const Color(0xFF1D222B) : Colors.white,
      innerSurfaceBg: isDark ? const Color(0xFF151920) : const Color(0xFFF6F3EB),
      borderColor: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE7DFCF),
      primaryText: isDark ? const Color(0xFFF3EFE6) : const Color(0xFF1F2421),
      secondaryText: isDark ? const Color(0xFFB1A99B) : const Color(0xFF5A6560),
      emerald: isDark ? const Color(0xFF34D399) : const Color(0xFF0F766E),
      emeraldSoftBg: isDark ? const Color(0xFF103329) : const Color(0xFFE8F6F2),
      amberGold: isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      amberSoftBg: isDark ? const Color(0xFF302312) : const Color(0xFFFEF7E6),
    );
  }
}

/// Ortak bölüm başlık satırı.
class TilavetSecdeSectionTitleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color accentColor;
  final Color textColor;

  const TilavetSecdeSectionTitleRow({
    super.key,
    required this.icon,
    required this.title,
    required this.accentColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: accentColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}

/// Üst kısımdaki modern Secde Âyeti başlık ve konum kartı.
class TilavetSecdeInfoHeroHeader extends StatelessWidget {
  final TilavetSecdeItem secdeItem;
  final bool isDark;
  final TilavetSecdeInfoPalette palette;
  final VoidCallback onClose;

  const TilavetSecdeInfoHeroHeader({
    super.key,
    required this.secdeItem,
    required this.isDark,
    required this.palette,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final gradientColors = isDark
        ? const [Color(0xFF14352C), Color(0xFF1A252B)]
        : const [Color(0xFFEAF7F2), Color(0xFFFCF6E6)];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.emerald.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.emerald.withValues(alpha: 0.16),
                  border: Border.all(
                    color: palette.amberGold.withValues(alpha: 0.55),
                  ),
                ),
                child: Center(
                  child: Text(
                    '۩',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: palette.emerald,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${secdeItem.no}. Tilâvet Secdesi Âyeti',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: palette.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Bu âyet, Kur'ân-ı Kerîm'deki 14 tilâvet secdesi âyetinden ${secdeItem.no}.'sidir.",
                      style: TextStyle(
                        fontSize: 12.2,
                        color: palette.secondaryText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                tooltip: 'Kapat',
                icon: Icon(Icons.close_rounded, color: palette.secondaryText),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _InfoMetaChip(
                label: '${secdeItem.sureName} Sûresi • ${secdeItem.ayetId}. Âyet',
                textColor: palette.emerald,
                bgColor: palette.emeraldSoftBg,
                borderColor: palette.emerald.withValues(alpha: 0.3),
              ),
              _InfoMetaChip(
                label: 'Sayfa ${secdeItem.page}',
                textColor: palette.primaryText,
                bgColor: palette.cardBg.withValues(alpha: isDark ? 0.65 : 0.85),
                borderColor: palette.borderColor,
              ),
              _InfoMetaChip(
                label: 'Vâcip (Hanefî)',
                textColor: palette.amberGold,
                bgColor: palette.amberSoftBg,
                borderColor: palette.amberGold.withValues(alpha: 0.38),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoMetaChip extends StatelessWidget {
  final String label;
  final Color textColor;
  final Color bgColor;
  final Color borderColor;

  const _InfoMetaChip({
    required this.label,
    required this.textColor,
    required this.bgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.8,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

/// Secde âyetinin Arapça metnini ve meâlini gösteren kart.
class TilavetSecdeVerseMealCard extends StatelessWidget {
  final String arabicText;
  final String mealText;
  final String arabicFont;
  final TilavetSecdeInfoPalette palette;

  const TilavetSecdeVerseMealCard({
    super.key,
    required this.arabicText,
    required this.mealText,
    required this.arabicFont,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final cleanedArabic = QuranWordHighlighter.formatArabicTextForFont(
      QuranWordHighlighter.cleanArabicText(arabicText),
      arabicFont,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TilavetSecdeSectionTitleRow(
            icon: Icons.auto_stories_rounded,
            title: 'Âyet ve Meâli',
            accentColor: palette.emerald,
            textColor: palette.primaryText,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: palette.innerSurfaceBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.borderColor),
            ),
            child: Text(
              cleanedArabic,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: arabicFont,
                fontSize: 23,
                height: 1.7,
                color: palette.primaryText,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: palette.amberSoftBg,
              borderRadius: BorderRadius.circular(12),
              border: Border(
                left: BorderSide(color: palette.amberGold, width: 3.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Âyetin Meâli',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: palette.amberGold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  mealText,
                  style: TextStyle(
                    fontSize: 13.8,
                    height: 1.5,
                    color: palette.primaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
