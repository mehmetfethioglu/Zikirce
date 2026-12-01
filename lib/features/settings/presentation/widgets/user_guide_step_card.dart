import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/user_guide_models.dart';

class UserGuideGroupedList extends StatelessWidget {
  final List<GuideStepItem> items;
  final List<GuideCategoryItem> categories;
  final String selectedCategory;
  final Set<int> expandedGuideIds;
  final AppThemeColors colors;
  final bool isTr;
  final bool isSearching;
  final ValueChanged<int> onToggleExpand;
  final ValueChanged<String> onOpenRoute;

  const UserGuideGroupedList({
    super.key,
    required this.items,
    required this.categories,
    required this.selectedCategory,
    required this.expandedGuideIds,
    required this.colors,
    required this.isTr,
    required this.isSearching,
    required this.onToggleExpand,
    required this.onOpenRoute,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    String? lastCategory;

    for (final item in items) {
      if (selectedCategory == 'all' && item.categoryId != lastCategory) {
        lastCategory = item.categoryId;
        final catMeta = categories.firstWhere(
          (c) => c.id == item.categoryId,
          orElse: () => categories.first,
        );
        children.add(
          _GuideCategoryDivider(
            emoji: catMeta.emoji,
            label: isTr ? '${catMeta.labelTr} Kılavuzu' : '${catMeta.labelEn} Guide',
            colors: colors,
          ),
        );
      }
      children.add(
        UserGuideStepCard(
          item: item,
          colors: colors,
          isTr: isTr,
          isExpanded: isSearching || expandedGuideIds.contains(item.id),
          onToggle: () => onToggleExpand(item.id),
          onOpenRoute: () => onOpenRoute(item.route),
        ),
      );
      children.add(const SizedBox(height: 10));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _GuideCategoryDivider extends StatelessWidget {
  final String emoji;
  final String label;
  final AppThemeColors colors;

  const _GuideCategoryDivider({
    required this.emoji,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 8),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: colors.accent,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Divider(color: colors.borderStroke, thickness: 1)),
        ],
      ),
    );
  }
}

class UserGuideStepCard extends StatelessWidget {
  final GuideStepItem item;
  final AppThemeColors colors;
  final bool isTr;
  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback onOpenRoute;

  const UserGuideStepCard({
    super.key,
    required this.item,
    required this.colors,
    required this.isTr,
    required this.isExpanded,
    required this.onToggle,
    required this.onOpenRoute,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isExpanded
              ? colors.accent.withValues(alpha: 0.45)
              : colors.borderStroke,
          width: isExpanded ? 1.3 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GuideCardHeader(
            item: item,
            colors: colors,
            isTr: isTr,
            isExpanded: isExpanded,
            onToggle: onToggle,
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: colors.borderStroke),
            _GuideCardExpandedBody(
              item: item,
              colors: colors,
              isTr: isTr,
              onOpenRoute: onOpenRoute,
            ),
          ],
        ],
      ),
    );
  }
}

class _GuideCardHeader extends StatelessWidget {
  final GuideStepItem item;
  final AppThemeColors colors;
  final bool isTr;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _GuideCardHeader({
    required this.item,
    required this.colors,
    required this.isTr,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticService.selectionClick();
        onToggle();
      },
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.accent.withValues(alpha: 0.25)),
              ),
              alignment: Alignment.center,
              child: Text(item.iconEmoji, style: const TextStyle(fontSize: 19)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title(isTr),
                    style: TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w800,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.summary(isTr),
                    style: TextStyle(
                      fontSize: 11.8,
                      height: 1.35,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: colors.cardBackgroundAlt,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: colors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideCardExpandedBody extends StatelessWidget {
  final GuideStepItem item;
  final AppThemeColors colors;
  final bool isTr;
  final VoidCallback onOpenRoute;

  const _GuideCardExpandedBody({
    required this.item,
    required this.colors,
    required this.isTr,
    required this.onOpenRoute,
  });

  @override
  Widget build(BuildContext context) {
    final steps = item.steps(isTr);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...List.generate(
            steps.length,
            (idx) => _GuideNumberedStepRow(
              stepNumber: idx + 1,
              text: steps[idx],
              colors: colors,
            ),
          ),
          const SizedBox(height: 4),
          _GuideProTipBox(proTip: item.proTip(isTr), colors: colors, isTr: isTr),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onOpenRoute,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.accent,
                side: BorderSide(color: colors.accent.withValues(alpha: 0.45)),
                backgroundColor: colors.accent.withValues(alpha: 0.06),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(item.iconData, size: 16),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.actionLabel(isTr),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, size: 15),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideNumberedStepRow extends StatelessWidget {
  final int stepNumber;
  final String text;
  final AppThemeColors colors;

  const _GuideNumberedStepRow({
    required this.stepNumber,
    required this.text,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$stepNumber',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: colors.accent,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.4,
                height: 1.45,
                color: colors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideProTipBox extends StatelessWidget {
  final String proTip;
  final AppThemeColors colors;
  final bool isTr;

  const _GuideProTipBox({
    required this.proTip,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('💡', style: TextStyle(fontSize: 15)),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 11.8,
                  height: 1.4,
                  color: colors.primaryText,
                ),
                children: [
                  TextSpan(
                    text: isTr ? 'Püf Noktası: ' : 'Pro Tip: ',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: colors.accent,
                    ),
                  ),
                  TextSpan(text: proTip),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
