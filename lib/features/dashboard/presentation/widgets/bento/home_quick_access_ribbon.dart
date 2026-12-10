import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/services/haptic_service.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../providers/home_quick_cards_provider.dart';
import 'home_quick_card_catalog.dart';
import 'home_quick_cards_customize_sheet.dart';

/// 3-up customizable quick-access card ribbon directly beneath MinimalHomeHeader.
class HomeQuickAccessRibbon extends ConsumerWidget {
  final bool compact;

  const HomeQuickAccessRibbon({super.key, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCards = ref.watch(homeQuickCardsProvider);
    final isTr = context.l10n.isTurkish;
    final colors = context.colors;
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.25);
    final ribbonHeight = (compact ? 56.0 : 62.0) * textScale;
    const cardGap = 8.0;
    const customizeGap = 6.0;
    final customizeWidth = compact ? 28.0 : 32.0;

    return SizedBox(
      height: ribbonHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardsViewportWidth =
              (constraints.maxWidth - customizeWidth - customizeGap)
                  .clamp(140.0, double.infinity);
          final threeUpCardWidth = (cardsViewportWidth - (cardGap * 2)) / 3;

          return Row(
            children: [
              Expanded(
                child: selectedCards.length <= 3
                    ? Row(
                        children: [
                          for (var i = 0; i < selectedCards.length; i++) ...[
                            if (i > 0) const SizedBox(width: cardGap),
                            Expanded(
                              child: HomeQuickAccessCardItem(
                                id: selectedCards[i],
                                height: ribbonHeight,
                                compact: compact,
                                onLongPress: () =>
                                    HomeQuickCardsCustomizeSheet.show(context),
                              ),
                            ),
                          ],
                        ],
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: selectedCards.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: cardGap),
                        itemBuilder: (_, index) => HomeQuickAccessCardItem(
                          id: selectedCards[index],
                          width: threeUpCardWidth,
                          height: ribbonHeight,
                          compact: compact,
                          onLongPress: () =>
                              HomeQuickCardsCustomizeSheet.show(context),
                        ),
                      ),
              ),
              const SizedBox(width: customizeGap),
              _QuickAccessCustomizeButton(
                key: const Key('home_quick_access_customize_btn'),
                width: customizeWidth,
                height: ribbonHeight,
                tooltip: isTr ? 'Kartları Özelleştir' : 'Customize Cards',
                cardBg: colors.cardBackground,
                borderColor: colors.borderStroke,
                iconColor: colors.secondaryTextAlt,
                onTap: () => HomeQuickCardsCustomizeSheet.show(context),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickAccessCustomizeButton extends StatelessWidget {
  final double width;
  final double height;
  final String tooltip;
  final Color cardBg;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _QuickAccessCustomizeButton({
    super.key,
    required this.width,
    required this.height,
    required this.tooltip,
    required this.cardBg,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: Semantics(
        button: true,
        label: tooltip,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () {
                HapticService.selectionClick();
                onTap();
              },
              borderRadius: BorderRadius.circular(14),
              child: Center(
                child: Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: iconColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
