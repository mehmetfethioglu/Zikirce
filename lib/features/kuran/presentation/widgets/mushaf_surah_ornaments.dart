import 'package:flutter/material.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import 'mushaf_page_palette.dart';

/// Tezhipli sûre başlık afişi (banner).
class MushafSurahBanner extends StatelessWidget {
  final SureMeta sure;
  final bool isDark;
  final String fontFamily;
  final bool showMealInfoToggle;
  final bool isIntroExpanded;
  final VoidCallback? onToggleIntro;

  const MushafSurahBanner({
    super.key,
    required this.sure,
    required this.isDark,
    required this.fontFamily,
    this.showMealInfoToggle = false,
    this.isIntroExpanded = false,
    this.onToggleIntro,
  });

  @override
  Widget build(BuildContext context) {
    final bannerBg = isDark
        ? const LinearGradient(
            colors: [Color(0xFF15191E), Color(0xFF1F2630), Color(0xFF15191E)],
          )
        : const LinearGradient(
            colors: [Color(0xFFFAF5EC), Color(0xFFF1E7D8), Color(0xFFFAF5EC)],
          );
    final borderColor = (isDark ? const Color(0xFFC5A358) : const Color(0xFFB58D3D))
        .withValues(alpha: 0.65);
    final innerBorder = (isDark ? const Color(0xFFC5A358) : const Color(0xFFB58D3D))
        .withValues(alpha: 0.28);
    final titleColor = isDark ? const Color(0xFFF3ECE0) : const Color(0xFF4A3410);
    final subtitleColor =
        isDark ? const Color(0xFFD4AF37) : const Color(0xFF8C6928);
    final arabicColor =
        isDark ? const Color(0xFFFFD54F) : const Color(0xFF6B4808);
    final goldAccent =
        isDark ? const Color(0xFFC5A358) : const Color(0xFFB58D3D);
    final hasIntro =
        showMealInfoToggle && (sure.mealInfo ?? '').trim().isNotEmpty;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        gradient: bannerBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: innerBorder, width: 0.8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _BannerLeftMeta(
                sure: sure,
                goldAccent: goldAccent,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
                hasIntro: hasIntro,
                isIntroExpanded: isIntroExpanded,
                onToggleIntro: onToggleIntro,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                QuranStyleArabicText(
                  text: sure.sureNameArabic,
                  fontFamilyOverride: fontFamily,
                  color: arabicColor,
                  fontSize: 22,
                  boldOverride: true,
                  highlightDivineOverride: false,
                  height: 1.35,
                  textAlign: TextAlign.right,
                ),
                const SizedBox(width: 6),
                Text('۞', style: TextStyle(color: goldAccent, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerLeftMeta extends StatelessWidget {
  final SureMeta sure;
  final Color goldAccent;
  final Color titleColor;
  final Color subtitleColor;
  final bool hasIntro;
  final bool isIntroExpanded;
  final VoidCallback? onToggleIntro;

  const _BannerLeftMeta({
    required this.sure,
    required this.goldAccent,
    required this.titleColor,
    required this.subtitleColor,
    required this.hasIntro,
    required this.isIntroExpanded,
    this.onToggleIntro,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('۞', style: TextStyle(color: goldAccent, fontSize: 11, fontWeight: FontWeight.bold)),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                '${sure.sureNameTurkish} Sûresi',
                style: TextStyle(
                  color: titleColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: [
              Text(
                '${sure.ayetCount} Âyet • Cüz ${sure.cuz}',
                style: TextStyle(color: subtitleColor, fontSize: 11, fontWeight: FontWeight.w500),
              ),
              if (hasIntro && onToggleIntro != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onToggleIntro,
                  child: Text(
                    isIntroExpanded ? 'Özeti Gizle ▲' : 'Sûre Özeti ▼',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Sûre hakkında özet bilgi kartı.
class MushafSurahIntroCard extends StatelessWidget {
  final SureMeta sureMeta;
  final bool isDark;
  final Color tezhipGold;
  final Color primaryTextColor;

  const MushafSurahIntroCard({
    super.key,
    required this.sureMeta,
    required this.isDark,
    required this.tezhipGold,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final cleanInfo = MushafPageHelpers.stripHtmlTags(sureMeta.mealInfo ?? '');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF181D24) : const Color(0xFFF6EFE0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tezhipGold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: tezhipGold),
              const SizedBox(width: 6),
              Text(
                '${sureMeta.sureNameTurkish} Sûresi Hakkında Bilgi',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            cleanInfo,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              height: 1.58,
              color: primaryTextColor.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sûre başı Besmele satırı.
class MushafBesmeleWidget extends StatelessWidget {
  final bool isDark;
  final String fontFamily;

  const MushafBesmeleWidget({
    super.key,
    required this.isDark,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(
        child: QuranStyleArabicText(
          text: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحٖيمِ',
          textAlign: TextAlign.center,
          fontFamilyOverride: fontFamily,
          fontSize: 22,
          color: isDark ? AppColors.gold400 : const Color(0xFF83590E),
          height: 1.8,
        ),
      ),
    );
  }
}
