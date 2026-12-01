import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/presentation/widgets/gold_diamond_exchange_sheet.dart';
import '../../../gamification/providers/gamification_providers.dart';

/// Top header bar for [IrfanMeydaniScreen] featuring Zikirce logo and wallet summary.
class IrfanHeaderBar extends StatelessWidget {
  const IrfanHeaderBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return Row(
      children: [
        const _IrfanHeaderLogoBadge(),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            l10n.irfanTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const _IrfanCurrencySummaryBar(),
      ],
    );
  }
}

class _IrfanHeaderLogoBadge extends StatelessWidget {
  const _IrfanHeaderLogoBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Image.asset(
      AppAssets.logo,
      width: 36,
      height: 36,
      cacheWidth: 144,
      cacheHeight: 144,
      filterQuality: FilterQuality.medium,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        Icons.auto_awesome_rounded,
        size: 28,
        color: colors.accent,
      ),
    );
  }
}

class _IrfanCurrencySummaryBar extends ConsumerWidget {
  const _IrfanCurrencySummaryBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gold = ref.watch(goldCountProvider.select((v) => v.valueOrNull ?? 0));
    final diamonds =
        ref.watch(diamondCountProvider.select((v) => v.valueOrNull ?? 0));
    final colors = context.colors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticService.selectionClick();
          GoldDiamondExchangeSheet.show(context);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.borderStroke),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🪙', style: TextStyle(fontSize: 13)),
              const SizedBox(width: 4),
              Text(
                '$gold',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 7),
                width: 1,
                height: 12,
                color: colors.borderStroke,
              ),
              const Text('💎', style: TextStyle(fontSize: 12.5)),
              const SizedBox(width: 4),
              Text(
                '$diamonds',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two-tab switcher separating Academy mode and 32 Farz library mode.
class IrfanSegmentedTabs extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;

  const IrfanSegmentedTabs({
    super.key,
    required this.selectedIndex,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentPill(
              label: l10n.irfanAcademyTab,
              icon: Icons.auto_awesome_rounded,
              isSelected: selectedIndex == 0,
              onTap: () => onSelectTab(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentPill(
              label: l10n.irfanLibraryTab,
              icon: Icons.menu_book_rounded,
              isSelected: selectedIndex == 1,
              onTap: () => onSelectTab(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            color: isSelected ? colors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : colors.secondaryTextAlt,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : colors.secondaryTextAlt,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
