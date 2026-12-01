import 'package:flutter/material.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/dashboard_providers.dart';
import 'zikir_distribution_painter.dart';

/// Dağılım alt penceresi üst tutamaç ve başlık satırı.
class ZikirDistributionHeader extends StatelessWidget {
  final int totalZikir;
  final int itemCount;
  final VoidCallback onClose;

  const ZikirDistributionHeader({
    super.key,
    required this.totalZikir,
    required this.itemCount,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final subtitle = itemCount > 0
        ? (l10n.isTurkish
            ? '${formatDistributionNumber(totalZikir)} zikir · $itemCount farklı zikir'
            : '${formatDistributionNumber(totalZikir)} dhikrs · $itemCount types')
        : (l10n.isTurkish
            ? 'Henüz zikir çekilmedi'
            : 'No dhikrs recorded yet');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4.5,
              decoration: BoxDecoration(
                color: colors.secondaryTextAlt.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.22),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.asset(
                    AppAssets.logo,
                    cacheWidth: 100,
                    cacheHeight: 100,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.bismillahDistributionTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  color: colors.secondaryTextAlt,
                  size: 22,
                ),
                onPressed: onClose,
                splashRadius: 20,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Merkez özet rozetli zikir dağılım halka grafiği.
class ZikirDistributionDonutPanel extends StatelessWidget {
  final List<ZikirDistributionItem> items;
  final int? selectedIndex;
  final ZikirDistributionItem? selectedItem;
  final int totalZikir;
  final bool isDark;

  const ZikirDistributionDonutPanel({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.selectedItem,
    required this.totalZikir,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(210, 210),
                painter: InteractiveZikirDonutPainter(
                  items: items,
                  selectedIndex: selectedIndex,
                  isDark: isDark,
                ),
              ),
              Container(
                width: 114,
                height: 114,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.cardBackground,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _DonutCenterContent(
                  selectedItem: selectedItem,
                  totalZikir: totalZikir,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutCenterContent extends StatelessWidget {
  final ZikirDistributionItem? selectedItem;
  final int totalZikir;

  const _DonutCenterContent({
    required this.selectedItem,
    required this.totalZikir,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final item = selectedItem;
    if (item == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            AppAssets.logo,
            width: 26,
            height: 26,
            cacheWidth: 80,
            cacheHeight: 80,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 4),
          Text(
            formatDistributionNumber(totalZikir),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          Text(
            l10n.bismillahTotal,
            style: TextStyle(fontSize: 10.5, color: colors.secondaryText),
          ),
        ],
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: item.color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '%${item.percentage.toStringAsFixed(1)}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: item.color,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          formatDistributionNumber(item.totalCount),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: colors.accent,
          ),
        ),
      ],
    );
  }
}

/// Hiç zikir kaydı olmadığında gösterilen boş durum kartı.
class ZikirDistributionEmptyState extends StatelessWidget {
  final VoidCallback onStartDhikr;

  const ZikirDistributionEmptyState({super.key, required this.onStartDhikr});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colors.headerBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.pie_chart_outline_rounded,
              size: 36,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.bismillahNoHistory,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.bismillahNoHistoryDesc,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: colors.secondaryText),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onStartDhikr,
            icon: const Icon(Icons.touch_app_rounded, size: 18),
            label: Text(l10n.isTurkish ? 'Zikir Çekmeye Başla' : 'Start Dhikr'),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
