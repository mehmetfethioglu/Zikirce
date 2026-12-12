import 'package:flutter/material.dart';

import '../../domain/taklit_tagsis_service.dart';

class TaklitTagsisCardViolationBox extends StatelessWidget {
  const TaklitTagsisCardViolationBox({
    super.key,
    required this.brandGroup,
    required this.isStoryFormat,
    required this.badgeColor,
    required this.isHazard,
  });

  final TaklitTagsisBrandGroup brandGroup;
  final bool isStoryFormat;
  final Color badgeColor;
  final bool isHazard;

  @override
  Widget build(BuildContext context) {
    final reasonsText = brandGroup.uniqueReasons.isNotEmpty
        ? brandGroup.uniqueReasons.join(' • ')
        : brandGroup.primaryReasonSummary;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isStoryFormat ? 13 : 10),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: badgeColor.withValues(alpha: 0.55), width: 1.4),
        boxShadow: [BoxShadow(color: badgeColor.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(isHazard ? Icons.dangerous_rounded : Icons.report_problem_rounded, color: badgeColor, size: isStoryFormat ? 17 : 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isHazard ? 'SAĞLIĞI TEHLİKEYE DÜŞÜREN GIDA' : 'TAKLİT VEYA TAĞŞİŞ TESPİTİ',
                  style: TextStyle(color: badgeColor, fontWeight: FontWeight.w900, fontSize: isStoryFormat ? 11 : 9.5, letterSpacing: 0.4),
                ),
              ),
            ],
          ),
          SizedBox(height: isStoryFormat ? 7 : 4),
          Text(
            'TESPİT EDİLEN UYGUNSUZLUK:',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: isStoryFormat ? 9.5 : 8, fontWeight: FontWeight.w700, letterSpacing: 0.3),
          ),
          const SizedBox(height: 2),
          Text(
            reasonsText,
            style: TextStyle(color: Colors.white, fontSize: isStoryFormat ? 14 : 12, fontWeight: FontWeight.w800, height: 1.25),
            maxLines: isStoryFormat ? 3 : 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class TaklitTagsisCardProductsBox extends StatelessWidget {
  const TaklitTagsisCardProductsBox({
    super.key,
    required this.brandGroup,
    required this.isStoryFormat,
    required this.badgeColor,
    required this.cardWidth,
  });

  final TaklitTagsisBrandGroup brandGroup;
  final bool isStoryFormat;
  final Color badgeColor;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    final visibleCount = isStoryFormat ? 3 : 1;
    final visibleProducts = brandGroup.products.take(visibleCount);
    final remainingCount = brandGroup.products.length - visibleCount;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isStoryFormat ? 12 : 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _ProductsHeaderRow(
            primaryCategory: brandGroup.primaryCategory,
            productCount: brandGroup.productCount,
            badgeColor: badgeColor,
            cardWidth: cardWidth,
          ),
          SizedBox(height: isStoryFormat ? 8 : 4),
          for (final product in visibleProducts)
            _ProductPreviewRow(productName: product.productName, badgeColor: badgeColor, isStoryFormat: isStoryFormat),
          if (remainingCount > 0)
            Padding(
              padding: const EdgeInsets.only(left: 14, top: 2),
              child: Text(
                '+$remainingCount diğer hileli ürün daha listede...',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 9, fontStyle: FontStyle.italic),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductsHeaderRow extends StatelessWidget {
  const _ProductsHeaderRow({
    required this.primaryCategory,
    required this.productCount,
    required this.badgeColor,
    required this.cardWidth,
  });

  final String primaryCategory;
  final int productCount;
  final Color badgeColor;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 10.5, color: badgeColor),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      primaryCategory,
                      style: TextStyle(color: badgeColor, fontSize: 9.5, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
          child: Text(
            '$productCount Kusurlu Ürün',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 9.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _ProductPreviewRow extends StatelessWidget {
  const _ProductPreviewRow({
    required this.productName,
    required this.badgeColor,
    required this.isStoryFormat,
  });

  final String productName;
  final Color badgeColor;
  final bool isStoryFormat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isStoryFormat ? 4 : 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.arrow_right_rounded, size: 14, color: badgeColor),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Text(
              productName,
              style: TextStyle(color: Colors.white, fontSize: isStoryFormat ? 11 : 10, fontWeight: FontWeight.w600, height: 1.2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class TaklitTagsisCardStoryEnrichment extends StatelessWidget {
  const TaklitTagsisCardStoryEnrichment({super.key, required this.badgeColor});

  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.035),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.verified_user_outlined, size: 16, color: badgeColor.withValues(alpha: 0.85)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '5996 Sayılı Kanun gereğince kamuoyuna ifşa edilen bu kayıt; halk sağlığı ve güvenilir gıda hakkını koruma amacıyla resmi sistemden paylaşılmıştır.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 9, height: 1.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: badgeColor.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline_rounded, size: 11, color: badgeColor),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'RESMİ BAKANLIK VERİSİ İLE DOĞRULANMIŞTIR',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: badgeColor.withValues(alpha: 0.9), fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 0.4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
