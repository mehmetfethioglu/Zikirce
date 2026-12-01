import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Drag handle, title bar and primary action row for [ZikirSelectionSheet].
class ZikirSelectionHeader extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isKeyboardOpen;
  final VoidCallback onAddNewTap;
  final VoidCallback onImportTap;

  const ZikirSelectionHeader({
    super.key,
    required this.colors,
    required this.l10n,
    required this.isKeyboardOpen,
    required this.onAddNewTap,
    required this.onImportTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        SizedBox(height: isKeyboardOpen ? 6 : 10),
        _SelectionTitleRow(
          colors: colors,
          l10n: l10n,
          isKeyboardOpen: isKeyboardOpen,
        ),
        SizedBox(height: isKeyboardOpen ? 6 : 10),
        if (!isKeyboardOpen) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _SheetActionButton(
                    icon: Icons.add_circle_outline_rounded,
                    label: l10n.addZikirNewTitle,
                    colors: colors,
                    isPrimary: true,
                    onTap: onAddNewTap,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SheetActionButton(
                    icon: Icons.archive_outlined,
                    label: l10n.addZikirImportTitle,
                    colors: colors,
                    isPrimary: false,
                    onTap: onImportTap,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _SelectionTitleRow extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isKeyboardOpen;

  const _SelectionTitleRow({
    required this.colors,
    required this.l10n,
    required this.isKeyboardOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.isTurkish ? 'Zikir Seçin' : 'Select Dhikr',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isKeyboardOpen ? 17 : 19,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
          ),
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.cardBackground,
                shape: BoxShape.circle,
                border: Border.all(color: colors.borderStroke),
              ),
              child: Icon(Icons.close_rounded, size: 18, color: colors.secondaryTextAlt),
            ),
          ),
        ],
      ),
    );
  }
}

/// Search field and category filter chips for [ZikirSelectionSheet].
class ZikirSelectionSearchAndFilters extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final TextEditingController searchController;
  final String searchQuery;
  final List<String> categories;
  final int selectedCategoryIndex;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<int> onCategorySelected;

  const ZikirSelectionSearchAndFilters({
    super.key,
    required this.colors,
    required this.l10n,
    required this.searchController,
    required this.searchQuery,
    required this.categories,
    required this.selectedCategoryIndex,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: colors.borderStroke.withValues(alpha: 0.7),
                width: 0.8,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 18, color: colors.secondaryTextAlt),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    style: TextStyle(color: colors.primaryText, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: l10n.zikirListSearchHint,
                      hintStyle: TextStyle(color: colors.tertiaryText, fontSize: 12),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (searchQuery.isNotEmpty)
                  InkWell(
                    onTap: onClearSearch,
                    child: Icon(Icons.clear_rounded, size: 16, color: colors.secondaryTextAlt),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 36,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, idx) {
              final isSelected = selectedCategoryIndex == idx;
              return ChoiceChip(
                label: Text(
                  categories[idx],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : colors.secondaryTextAlt,
                  ),
                ),
                selected: isSelected,
                selectedColor: colors.accent,
                backgroundColor: colors.cardBackground,
                visualDensity: VisualDensity.compact,
                side: BorderSide(
                  color: isSelected ? colors.accent : colors.borderStroke.withValues(alpha: 0.6),
                  width: 0.8,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                onSelected: (_) => onCategorySelected(idx),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SheetActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppThemeColors colors;
  final bool isPrimary;
  final VoidCallback onTap;

  const _SheetActionButton({
    required this.icon,
    required this.label,
    required this.colors,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPrimary ? colors.accent.withValues(alpha: 0.13) : colors.cardBackground;
    final fgColor = isPrimary ? colors.accent : colors.primaryText;
    final borderColor = isPrimary ? colors.accent.withValues(alpha: 0.35) : colors.borderStroke;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: colors.accent),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fgColor),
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
