import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Displays verified Turkish supermarket availability badges, net weight/volume,
/// reference shelf price, and TGK legal food operator / producer identity.
class MarketIdentityCard extends StatelessWidget {
  final List<String> marketChains;
  final String? netQuantity;
  final String? legalProducer;
  final double? referencePriceTry;

  const MarketIdentityCard({
    super.key,
    required this.marketChains,
    this.netQuantity,
    this.legalProducer,
    this.referencePriceTry,
  });

  @override
  Widget build(BuildContext context) {
    final Color surfaceColor = context.surfaceColor;
    final Color borderColor = context.cardBorderColor;
    final Color textPrimary = context.textPrimaryColor;
    final bool hasPills = netQuantity != null || referencePriceTry != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.storefront_rounded,
                size: 18,
                color: AppColors.primaryEmerald,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Market Zincirleri & Ürün Kimliği',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (marketChains.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: marketChains
                  .map((String chain) => MarketChainBadge(chainName: chain))
                  .toList(),
            ),
          ],
          if (hasPills) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (netQuantity != null)
                  ProductMetaChip(
                    icon: Icons.scale_rounded,
                    label: 'Net Miktar: $netQuantity',
                    accentColor: AppColors.primaryMint,
                  ),
                if (referencePriceTry != null)
                  ProductMetaChip(
                    icon: Icons.sell_outlined,
                    label:
                        'Ref. Fiyat: ₺${referencePriceTry!.toStringAsFixed(2)}',
                    accentColor: AppColors.primaryEmerald,
                  ),
              ],
            ),
          ],
          if (legalProducer != null) ...[
            const SizedBox(height: 10),
            LegalProducerBanner(legalProducer: legalProducer!),
          ],
        ],
      ),
    );
  }
}

/// Atomic badge for national Turkish supermarket chains (`BİM`, `A101`, `ŞOK`, `Migros`, `CarrefourSA`, `Tarım Kredi`, `Hakmar`).
class MarketChainBadge extends StatelessWidget {
  final String chainName;

  const MarketChainBadge({super.key, required this.chainName});

  static const Map<String, Color> _chainAccentColors = <String, Color>{
    'bim': Color(0xFFE11D48),
    'bım': Color(0xFFE11D48),
    'bi̇m': Color(0xFFE11D48),
    'a101': Color(0xFF0284C7),
    'şok': Color(0xFFD97706),
    'sok': Color(0xFFD97706),
    'migros': Color(0xFFEA580C),
    'carrefoursa': Color(0xFF2563EB),
    'tarım kredi': AppColors.primaryEmerald,
    'tarim kredi': AppColors.primaryEmerald,
    'hakmar': Color(0xFF0D9488),
  };

  static Color _resolveChainAccent(String chain) =>
      _chainAccentColors[chain.toLowerCase()] ?? AppColors.primaryMint;

  @override
  Widget build(BuildContext context) {
    final Color accent = _resolveChainAccent(chainName);
    final bool isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.55 : 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            chainName,
            style: TextStyle(
              color: isDark ? Colors.white : accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Atomic metadata pill for net quantity and reference market price.
class ProductMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accentColor;

  const ProductMetaChip({
    super.key,
    required this.icon,
    required this.label,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final Color subtleBg = context.subtleSurfaceColor;
    final Color borderColor = context.cardBorderColor;
    final Color textPrimary = context.textPrimaryColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: subtleBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accentColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Atomic row displaying the verified TGK food business operator / legal manufacturer.
class LegalProducerBanner extends StatelessWidget {
  final String legalProducer;

  const LegalProducerBanner({super.key, required this.legalProducer});

  @override
  Widget build(BuildContext context) {
    final Color subtleBg = context.subtleSurfaceColor;
    final Color textSecondary = context.textSecondaryColor;
    final Color textPrimary = context.textPrimaryColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: subtleBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.verified_outlined,
              size: 15,
              color: AppColors.primaryMint,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: textSecondary,
                ),
                children: [
                  const TextSpan(
                    text: 'Gıda İşletmecisi / Üretici: ',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: legalProducer,
                    style: TextStyle(
                      color: textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
