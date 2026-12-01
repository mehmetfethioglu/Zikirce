import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/hatim_duasi_data.dart';

/// Kur'ân okuma sayfasındaki (`MushafPageWidget._buildSurahBanner`) tezhipli sûre
/// serlevhası ile birebir aynı görsel dilde Matbû Hatim Duası Levhası.
class HatimDuasiMushafLevhaBanner extends StatelessWidget {
  final bool isDark;
  final String arabicFont;
  final int totalClauses;

  const HatimDuasiMushafLevhaBanner({
    super.key,
    required this.isDark,
    required this.arabicFont,
    required this.totalClauses,
  });

  @override
  Widget build(BuildContext context) {
    final bannerBg = isDark
        ? const LinearGradient(
            colors: [Color(0xFF15191E), Color(0xFF1F2630), Color(0xFF15191E)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          )
        : const LinearGradient(
            colors: [Color(0xFFFAF5EC), Color(0xFFF1E7D8), Color(0xFFFAF5EC)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          );
    final borderColor = isDark
        ? const Color(0xFFC5A358).withValues(alpha: 0.65)
        : const Color(0xFFB58D3D).withValues(alpha: 0.65);
    final innerBorderColor = isDark
        ? const Color(0xFFC5A358).withValues(alpha: 0.25)
        : const Color(0xFFB58D3D).withValues(alpha: 0.30);
    final goldAccent =
        isDark ? const Color(0xFFC5A358) : const Color(0xFFB58D3D);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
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
          border: Border.all(color: innerBorderColor, width: 0.8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: _LevhaBannerLeftTitle(
                isDark: isDark,
                totalClauses: totalClauses,
                goldAccent: goldAccent,
              ),
            ),
            _LevhaBannerRightArabic(
              isDark: isDark,
              arabicFont: arabicFont,
              goldAccent: goldAccent,
            ),
          ],
        ),
      ),
    );
  }
}

class _LevhaBannerLeftTitle extends StatelessWidget {
  final bool isDark;
  final int totalClauses;
  final Color goldAccent;

  const _LevhaBannerLeftTitle({
    required this.isDark,
    required this.totalClauses,
    required this.goldAccent,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor =
        isDark ? const Color(0xFFF3ECE0) : const Color(0xFF4A3410);
    final subtitleColor =
        isDark ? const Color(0xFFD4AF37) : const Color(0xFF8C6928);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '۞',
              style: TextStyle(
                color: goldAccent,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                'Matbû Hatm-i Şerîf Duası',
                style: TextStyle(
                  color: titleColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.0,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Text(
            '$totalClauses Fasıl • Cüz 30 Sonu',
            style: TextStyle(
              color: subtitleColor,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _LevhaBannerRightArabic extends StatelessWidget {
  final bool isDark;
  final String arabicFont;
  final Color goldAccent;

  const _LevhaBannerRightArabic({
    required this.isDark,
    required this.arabicFont,
    required this.goldAccent,
  });

  @override
  Widget build(BuildContext context) {
    final arabicTitleColor =
        isDark ? const Color(0xFFFFD54F) : const Color(0xFF6B4808);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          QuranWordHighlighter.formatArabicTextForFont(
            HatimDuasiData.arabicTitle,
            arabicFont,
          ),
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: arabicFont,
            color: arabicTitleColor,
            fontSize: 21,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '۞',
          style: TextStyle(
            color: goldAccent,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class HatimDuasiSerlevhaHeader extends StatelessWidget {
  final bool isDark;
  final String arabicFont;
  final double fontScale;
  final Color goldColor;
  final Color secondaryTextColor;

  const HatimDuasiSerlevhaHeader({
    super.key,
    required this.isDark,
    required this.arabicFont,
    required this.fontScale,
    required this.goldColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF231F17) : const Color(0xFFFDF8EB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
          width: 1.3,
        ),
      ),
      child: CustomPaint(
        painter: _HatimDuasiTezhipCornerPainter(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
        ),
        child: Column(
          children: [
            Text(
              QuranWordHighlighter.formatArabicTextForFont(
                HatimDuasiData.arabicTitle,
                arabicFont,
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: arabicFont,
                fontSize: 22 * fontScale,
                fontWeight: FontWeight.bold,
                color: goldColor,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              HatimDuasiData.turkishSubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: secondaryTextColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HatimDuasiTezhipCornerPainter extends CustomPainter {
  final Color color;

  const _HatimDuasiTezhipCornerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const radius = 14.0;
    final corners = [
      const Offset(8, 8),
      Offset(size.width - 8, 8),
      Offset(8, size.height - 8),
      Offset(size.width - 8, size.height - 8),
    ];

    for (final center in corners) {
      canvas.drawCircle(center, radius * 0.45, paint);
      for (int i = 0; i < 4; i++) {
        final angle = (i * math.pi) / 2;
        final dx = center.dx + math.cos(angle) * (radius * 0.35);
        final dy = center.dy + math.sin(angle) * (radius * 0.35);
        canvas.drawCircle(Offset(dx, dy), 2.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HatimDuasiTezhipCornerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
