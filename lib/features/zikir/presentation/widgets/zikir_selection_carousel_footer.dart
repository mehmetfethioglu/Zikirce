import 'dart:ui';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'zikir_vakur_card.dart';

/// Carousel page view and pagination footer for [ZikirSelectionSheet].
class ZikirSelectionCarouselArea extends StatelessWidget {
  final AsyncValue<List<Zikir>> zikirsAsync;
  final List<Zikir> filtered;
  final int currentPage;
  final int? selectedZikirId;
  final Set<int> expandedZikirIds;
  final PageController pageController;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isDark;
  final bool isKeyboardOpen;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool highlightDivine;
  final ValueChanged<int> onPageChanged;
  final void Function(int targetPage, int maxLength) onGoToPage;
  final ValueChanged<int> onToggleExpand;
  final ValueChanged<Zikir> onToggleFavorite;
  final Future<void> Function(int zikirId, Insertable<Zikir> comp) onSaveEdit;
  final Future<void> Function(int zikirId) onResetCount;
  final Future<void> Function(int zikirId) onDelete;
  final ValueChanged<Zikir> onStartZikir;

  const ZikirSelectionCarouselArea({
    super.key,
    required this.zikirsAsync,
    required this.filtered,
    required this.currentPage,
    required this.selectedZikirId,
    required this.expandedZikirIds,
    required this.pageController,
    required this.colors,
    required this.l10n,
    required this.isDark,
    required this.isKeyboardOpen,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.highlightDivine,
    required this.onPageChanged,
    required this.onGoToPage,
    required this.onToggleExpand,
    required this.onToggleFavorite,
    required this.onSaveEdit,
    required this.onResetCount,
    required this.onDelete,
    required this.onStartZikir,
  });

  @override
  Widget build(BuildContext context) {
    return zikirsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: Text(
          l10n.isTurkish ? 'Yüklenemedi' : 'Failed to load',
          style: TextStyle(color: colors.secondaryTextAlt),
        ),
      ),
      data: (_) {
        if (filtered.isEmpty) {
          return Center(
            child: Text(
              l10n.isTurkish ? 'Kayıt bulunamadı' : 'No records found',
              style: TextStyle(color: colors.secondaryTextAlt),
            ),
          );
        }

        final safePage = currentPage.clamp(0, filtered.length - 1);
        return Column(
          children: [
            Expanded(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                  },
                ),
                child: PageView.builder(
                  controller: pageController,
                  physics: const BouncingScrollPhysics(),
                  itemCount: filtered.length,
                  onPageChanged: onPageChanged,
                  itemBuilder: (context, index) => _ZikirCarouselItem(
                    zikir: filtered[index],
                    index: index,
                    safePage: safePage,
                    selectedZikirId: selectedZikirId,
                    expandedZikirIds: expandedZikirIds,
                    l10n: l10n,
                    isDark: isDark,
                    arabicFontFamily: arabicFontFamily,
                    isBoldArabic: isBoldArabic,
                    highlightDivine: highlightDivine,
                    onToggleExpand: onToggleExpand,
                    onToggleFavorite: onToggleFavorite,
                    onSaveEdit: onSaveEdit,
                    onResetCount: onResetCount,
                    onDelete: onDelete,
                    onStartZikir: onStartZikir,
                  ),
                ),
              ),
            ),
            if (!isKeyboardOpen)
              _ZikirSelectionCarouselFooter(
                safePage: safePage,
                totalCount: filtered.length,
                colors: colors,
                onPrevious: safePage > 0
                    ? () => onGoToPage(safePage - 1, filtered.length)
                    : null,
                onNext: safePage < filtered.length - 1
                    ? () => onGoToPage(safePage + 1, filtered.length)
                    : null,
              ),
          ],
        );
      },
    );
  }
}

class _ZikirCarouselItem extends StatelessWidget {
  final Zikir zikir;
  final int index;
  final int safePage;
  final int? selectedZikirId;
  final Set<int> expandedZikirIds;
  final AppLocalizations l10n;
  final bool isDark;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool highlightDivine;
  final ValueChanged<int> onToggleExpand;
  final ValueChanged<Zikir> onToggleFavorite;
  final Future<void> Function(int zikirId, Insertable<Zikir> comp) onSaveEdit;
  final Future<void> Function(int zikirId) onResetCount;
  final Future<void> Function(int zikirId) onDelete;
  final ValueChanged<Zikir> onStartZikir;

  const _ZikirCarouselItem({
    required this.zikir,
    required this.index,
    required this.safePage,
    required this.selectedZikirId,
    required this.expandedZikirIds,
    required this.l10n,
    required this.isDark,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.highlightDivine,
    required this.onToggleExpand,
    required this.onToggleFavorite,
    required this.onSaveEdit,
    required this.onResetCount,
    required this.onDelete,
    required this.onStartZikir,
  });

  @override
  Widget build(BuildContext context) {
    final isExpanded = expandedZikirIds.contains(zikir.id);
    final isActiveSelected = zikir.id == selectedZikirId;

    return ZikirVakurCard(
      zikir: zikir,
      index: index,
      isCurrentCard: index == safePage,
      isExpanded: isExpanded,
      isActiveSelected: isActiveSelected,
      isDark: isDark,
      arabicFontFamily: arabicFontFamily,
      isBoldArabic: isBoldArabic,
      highlightDivine: highlightDivine,
      arabicFontSize: ZikirCardStyleHelper.resolveArabicFontSize(
        zikir.arabic ?? '',
        isExpanded,
      ),
      virtueTitle: ZikirCardStyleHelper.getVirtueSectionTitle(
        zikir.category,
        l10n,
      ),
      primaryActionIcon: isActiveSelected
          ? Icons.check_circle_outline_rounded
          : Icons.fingerprint_rounded,
      primaryActionLabel: isActiveSelected
          ? (l10n.isTurkish ? 'Devam Et' : 'Continue')
          : (l10n.isTurkish ? 'Zikre Başla' : 'Start Dhikr'),
      onToggleExpand: () => onToggleExpand(zikir.id),
      onToggleFavorite: () {
        HapticService.selectionClick();
        onToggleFavorite(zikir);
      },
      onSaveEdit: (comp) => onSaveEdit(zikir.id, comp),
      onResetCount: () => onResetCount(zikir.id),
      onDelete: () => onDelete(zikir.id),
      onStartZikir: () => onStartZikir(zikir),
    );
  }
}

class _ZikirSelectionCarouselFooter extends StatelessWidget {
  final int safePage;
  final int totalCount;
  final AppThemeColors colors;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const _ZikirSelectionCarouselFooter({
    required this.safePage,
    required this.totalCount,
    required this.colors,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: onPrevious,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.chevron_left_rounded,
              size: 22,
              color: onPrevious != null
                  ? colors.secondaryTextAlt
                  : colors.tertiaryText.withValues(alpha: 0.35),
            ),
          ),
          Text(
            '${safePage + 1} / $totalCount',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              color: colors.secondaryTextAlt,
            ),
          ),
          IconButton(
            onPressed: onNext,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: onNext != null
                  ? colors.secondaryTextAlt
                  : colors.tertiaryText.withValues(alpha: 0.35),
            ),
          ),
        ],
      ),
    );
  }
}
