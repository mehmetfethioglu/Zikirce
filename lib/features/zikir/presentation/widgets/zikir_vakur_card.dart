import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/zikir_seed_data.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'zikir_vakur_card_sections.dart';

export 'zikir_action_menu.dart' show ZikirActionMenu;
export 'zikir_card_style_helper.dart' show ZikirCardStyleHelper;

/// Dignified single-responsibility Dhikr Card widget shared across ZikirListScreen & ZikirSelectionSheet.
class ZikirVakurCard extends StatelessWidget {
  final Zikir zikir;
  final int index;
  final bool isCurrentCard;
  final bool isExpanded;
  final bool isActiveSelected;
  final bool isDark;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool highlightDivine;
  final double arabicFontSize;
  final String virtueTitle;
  final String? primaryActionLabel;
  final IconData? primaryActionIcon;
  final VoidCallback onToggleExpand;
  final VoidCallback onToggleFavorite;
  final Future<void> Function(Insertable<Zikir>) onSaveEdit;
  final Future<void> Function() onResetCount;
  final Future<void> Function() onDelete;
  final VoidCallback onStartZikir;

  const ZikirVakurCard({
    super.key,
    required this.zikir,
    required this.index,
    required this.isCurrentCard,
    required this.isExpanded,
    required this.isActiveSelected,
    required this.isDark,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.highlightDivine,
    required this.arabicFontSize,
    required this.virtueTitle,
    this.primaryActionLabel,
    this.primaryActionIcon,
    required this.onToggleExpand,
    required this.onToggleFavorite,
    required this.onSaveEdit,
    required this.onResetCount,
    required this.onDelete,
    required this.onStartZikir,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final progress =
        (zikir.currentCount / (zikir.target > 0 ? zikir.target : 1)).clamp(0.0, 1.0);
    final virtue = ZikirSeedData.getVirtueForZikir(zikir.name, arabic: zikir.arabic);
    final resolvedVirtueText = (virtue != null && virtue.trim().isNotEmpty)
        ? virtue
        : (l10n.isTurkish
            ? '${zikir.name} (${zikir.category}) — Günlük hedef: ${zikir.target} adet.'
            : '${zikir.name} (${zikir.category}) — Target: ${zikir.target}.');

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 330;
        final isUltraCompact = constraints.maxHeight < 275;
        final effectiveArabicSize =
            isCompact ? (arabicFontSize * 0.80).clamp(18.0, 30.0) : arabicFontSize;

        final cardBody = _ZikirVakurCardBody(
          card: this,
          progress: progress,
          resolvedVirtueText: resolvedVirtueText,
          effectiveArabicSize: effectiveArabicSize,
          isCompact: isCompact,
          isUltraCompact: isUltraCompact,
        );

        return AnimatedScale(
          scale: isCurrentCard ? 1.0 : 0.95,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: isCurrentCard ? 1.0 : 0.55,
            duration: const Duration(milliseconds: 260),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 6,
                vertical: isCompact ? 4 : 8,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onToggleExpand,
                  borderRadius: BorderRadius.circular(24),
                  splashColor: colors.accent.withValues(alpha: 0.05),
                  highlightColor: colors.accent.withValues(alpha: 0.03),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    padding: EdgeInsets.fromLTRB(
                      isCompact ? 18 : 24,
                      isCompact ? 12 : 20,
                      isCompact ? 16 : 20,
                      isCompact ? 12 : 20,
                    ),
                    decoration: BoxDecoration(
                      color: colors.cardBackground,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isActiveSelected
                            ? colors.accent.withValues(alpha: 0.65)
                            : colors.borderStroke.withValues(alpha: isDark ? 0.6 : 0.85),
                        width: isActiveSelected ? 1.5 : 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: isUltraCompact
                        ? SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: cardBody,
                          )
                        : cardBody,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ZikirVakurCardBody extends StatelessWidget {
  final ZikirVakurCard card;
  final double progress;
  final String resolvedVirtueText;
  final double effectiveArabicSize;
  final bool isCompact;
  final bool isUltraCompact;

  const _ZikirVakurCardBody({
    required this.card,
    required this.progress,
    required this.resolvedVirtueText,
    required this.effectiveArabicSize,
    required this.isCompact,
    required this.isUltraCompact,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final calligraphy = ZikirVakurArabicCalligraphy(
      zikir: card.zikir,
      fontSize: effectiveArabicSize,
      arabicFontFamily: card.arabicFontFamily,
      isBoldArabic: card.isBoldArabic,
      isDark: card.isDark,
      highlightDivine: card.highlightDivine,
    );
    final virtuePanel = ZikirVakurVirtuePanel(
      virtueTitle: card.virtueTitle,
      virtueText: resolvedVirtueText,
      isExpanded: card.isExpanded,
      isCompact: isCompact,
      isUltraCompact: isUltraCompact,
    );

    return Column(
      mainAxisSize: isUltraCompact ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZikirVakurTopRow(
          zikir: card.zikir,
          index: card.index,
          isActiveSelected: card.isActiveSelected,
          onToggleFavorite: card.onToggleFavorite,
          onSaveEdit: card.onSaveEdit,
          onResetCount: card.onResetCount,
          onDelete: card.onDelete,
        ),
        SizedBox(height: isCompact ? 6 : 12),
        Text(
          card.zikir.name,
          textAlign: TextAlign.center,
          maxLines: isCompact ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isCompact ? 16 : 18,
            fontWeight: FontWeight.w700,
            color: colors.primaryText,
            letterSpacing: -0.2,
            height: 1.25,
          ),
        ),
        if (!isCompact) ...[
          const SizedBox(height: 10),
          Center(
            child: Container(width: 32, height: 1, color: colors.borderStroke),
          ),
        ],
        if (isUltraCompact) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: calligraphy,
          ),
          virtuePanel,
        ] else
          Expanded(
            child: Column(
              children: [
                Expanded(
                  flex: card.isExpanded ? 5 : 8,
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: isCompact ? 6 : 12,
                      ),
                      child: calligraphy,
                    ),
                  ),
                ),
                if (card.isExpanded) Expanded(flex: 6, child: virtuePanel) else virtuePanel,
              ],
            ),
          ),
        SizedBox(height: isCompact ? 8 : 12),
        ZikirVakurFooterSection(
          zikir: card.zikir,
          progress: progress,
          isCompact: isCompact,
          isActiveSelected: card.isActiveSelected,
          primaryActionLabel: card.primaryActionLabel,
          primaryActionIcon: card.primaryActionIcon,
          onStartZikir: card.onStartZikir,
        ),
      ],
    );
  }
}
