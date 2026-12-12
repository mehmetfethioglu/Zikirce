import 'package:flutter/material.dart';

import '../../../../core/widgets/kilerce_logo_mark.dart';
import '../../domain/taklit_tagsis_service.dart';
import 'taklit_tagsis_share_card_parts.dart';

class TaklitTagsisShareVisualCard extends StatelessWidget {
  const TaklitTagsisShareVisualCard({
    super.key,
    required this.brandGroup,
    required this.isStoryFormat,
    required this.badgeColor,
    required this.isHazard,
  });

  static const double cardWidth = 340;
  static const List<Color> _hazardGradient = [
    Color(0xFF260808),
    Color(0xFF140404),
    Color(0xFF1F0606),
    Color(0xFF0C0202),
  ];
  static const List<Color> _adulterationGradient = [
    Color(0xFF241905),
    Color(0xFF130D02),
    Color(0xFF1D1403),
    Color(0xFF0C0801),
  ];

  final TaklitTagsisBrandGroup brandGroup;
  final bool isStoryFormat;
  final Color badgeColor;
  final bool isHazard;

  @override
  Widget build(BuildContext context) {
    final double cardHeight = isStoryFormat ? 604 : 350;

    return Container(
      width: cardWidth,
      height: cardHeight,
      padding: EdgeInsets.symmetric(horizontal: isStoryFormat ? 20 : 16, vertical: isStoryFormat ? 20 : 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: badgeColor.withValues(alpha: 0.75), width: 1.8),
        gradient: LinearGradient(
          colors: isHazard ? _hazardGradient : _adulterationGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.35, 0.75, 1.0],
        ),
        boxShadow: [
          BoxShadow(color: badgeColor.withValues(alpha: 0.28), blurRadius: 28, spreadRadius: 2),
          BoxShadow(color: Colors.black.withValues(alpha: 0.8), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TaklitTagsisCardHeader(
            announcedAt: brandGroup.latestAnnouncedAt,
            isStoryFormat: isStoryFormat,
            badgeColor: badgeColor,
            isHazard: isHazard,
          ),
          TaklitTagsisCardBrandSection(
            brandName: brandGroup.brandName,
            companyName: brandGroup.companyName,
            isStoryFormat: isStoryFormat,
          ),
          TaklitTagsisCardViolationBox(
            brandGroup: brandGroup,
            isStoryFormat: isStoryFormat,
            badgeColor: badgeColor,
            isHazard: isHazard,
          ),
          TaklitTagsisCardProductsBox(
            brandGroup: brandGroup,
            isStoryFormat: isStoryFormat,
            badgeColor: badgeColor,
            cardWidth: cardWidth,
          ),
          if (isStoryFormat) TaklitTagsisCardStoryEnrichment(badgeColor: badgeColor),
          const TaklitTagsisCardFooter(),
        ],
      ),
    );
  }
}

class TaklitTagsisCardHeader extends StatelessWidget {
  const TaklitTagsisCardHeader({
    super.key,
    required this.announcedAt,
    required this.isStoryFormat,
    required this.badgeColor,
    required this.isHazard,
  });

  static const List<String> _months = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  final DateTime announcedAt;
  final bool isStoryFormat;
  final Color badgeColor;
  final bool isHazard;

  String _formatDate(DateTime dt) => '${dt.day} ${_months[dt.month - 1]} ${dt.year}';

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: isStoryFormat ? 38 : 32,
          height: isStoryFormat ? 38 : 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: badgeColor.withValues(alpha: 0.16),
            border: Border.all(color: badgeColor, width: 1.5),
            boxShadow: [BoxShadow(color: badgeColor.withValues(alpha: 0.25), blurRadius: 6)],
          ),
          child: Center(
            child: Icon(isHazard ? Icons.gavel_rounded : Icons.shield_rounded, color: badgeColor, size: isStoryFormat ? 20 : 16),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'T.C. TARIM VE ORMAN BAKANLIĞI',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: isStoryFormat ? 11.5 : 10, letterSpacing: 0.4),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text(
                'RESMİ KAMUOYU DUYURUSU • 5996 SAYILI KANUN',
                style: TextStyle(color: badgeColor, fontSize: isStoryFormat ? 8.5 : 7.5, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: EdgeInsets.symmetric(horizontal: isStoryFormat ? 7 : 6, vertical: isStoryFormat ? 3.5 : 2.5),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: badgeColor.withValues(alpha: 0.45)),
          ),
          child: Text(
            _formatDate(announcedAt),
            style: TextStyle(color: badgeColor, fontSize: isStoryFormat ? 9.5 : 8.5, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class TaklitTagsisCardBrandSection extends StatelessWidget {
  const TaklitTagsisCardBrandSection({
    super.key,
    required this.brandName,
    required this.companyName,
    required this.isStoryFormat,
  });

  final String brandName;
  final String companyName;
  final bool isStoryFormat;

  @override
  Widget build(BuildContext context) {
    final double titleFontSize = isStoryFormat
        ? (brandName.length > 25 ? 19 : 22)
        : (brandName.length > 25 ? 15.5 : 17.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          brandName,
          style: TextStyle(color: Colors.white, fontSize: titleFontSize, fontWeight: FontWeight.w900, letterSpacing: -0.3, height: 1.15),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.domain_rounded, size: isStoryFormat ? 13 : 11, color: Colors.white.withValues(alpha: 0.6)),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                companyName,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: isStoryFormat ? 11 : 9.5, fontWeight: FontWeight.w500, height: 1.25),
                maxLines: isStoryFormat ? 3 : 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class TaklitTagsisCardFooter extends StatelessWidget {
  const TaklitTagsisCardFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              KilerceLogoMark(size: 24, borderRadius: 6, showShadow: false),
              SizedBox(width: 7),
              Text('Kilerce', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
            ],
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Tüketmeden Önce Kontrol Edin',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 9, fontWeight: FontWeight.w500, letterSpacing: 0.2),
            ),
          ),
        ],
      ),
    );
  }
}
