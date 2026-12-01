import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/user_guide_models.dart';

class UserGuideSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String searchQuery;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<String> onQuickKeywordTap;
  final VoidCallback onClear;

  const UserGuideSearchBar({
    super.key,
    required this.controller,
    required this.searchQuery,
    required this.isTr,
    required this.colors,
    required this.onQuickKeywordTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final quickTags = isTr
        ? const [
            'Ok ile takip',
            'Külliyat',
            'Odak modu',
            'Kaza havuzu',
            'Hafızlık',
            'Yedekleme',
            'Widget',
          ]
        : const [
            'Arrow pointer',
            'Corpus',
            'Focus mode',
            'Qada pool',
            'Hifz',
            'Backup',
            'Widget',
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: searchQuery.isNotEmpty ? colors.accent : colors.borderStroke,
              width: searchQuery.isNotEmpty ? 1.4 : 1.0,
            ),
          ),
          child: TextField(
            controller: controller,
            style: TextStyle(fontSize: 13.5, color: colors.primaryText),
            decoration: InputDecoration(
              hintText: isTr
                  ? 'Kılavuzda ara: "ok ile takip", "kaza", "külliyat", "odak", "yedek"...'
                  : 'Search guide: "arrow pointer", "qada", "corpus", "focus", "backup"...',
              hintStyle: TextStyle(fontSize: 12.5, color: colors.tertiaryText),
              prefixIcon: Icon(Icons.search_rounded, color: colors.accent, size: 20),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close_rounded, color: colors.secondaryTextAlt, size: 18),
                      onPressed: () {
                        HapticService.selectionClick();
                        onClear();
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _QuickSearchChipsRow(
          quickTags: quickTags,
          searchQuery: searchQuery,
          colors: colors,
          onQuickKeywordTap: onQuickKeywordTap,
        ),
      ],
    );
  }
}

class _QuickSearchChipsRow extends StatelessWidget {
  final List<String> quickTags;
  final String searchQuery;
  final AppThemeColors colors;
  final ValueChanged<String> onQuickKeywordTap;

  const _QuickSearchChipsRow({
    required this.quickTags,
    required this.searchQuery,
    required this.colors,
    required this.onQuickKeywordTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: quickTags.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final tag = quickTags[index];
          final isSelected = normalizeGuideSearch(searchQuery) == normalizeGuideSearch(tag);
          return InkWell(
            onTap: () {
              HapticService.selectionClick();
              onQuickKeywordTap(tag);
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.accent.withValues(alpha: 0.18)
                    : colors.cardBackgroundAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? colors.accent : colors.borderStroke,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '# $tag',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? colors.accent : colors.secondaryTextAlt,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class UserGuideCategoryChips extends StatelessWidget {
  final List<GuideCategoryItem> categories;
  final String selectedCategory;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<String> onSelected;

  const UserGuideCategoryChips({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.isTr,
    required this.colors,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = selectedCategory == cat.id;
          return InkWell(
            onTap: () {
              HapticService.selectionClick();
              onSelected(cat.id);
            },
            borderRadius: BorderRadius.circular(18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? colors.accent : colors.cardBackground,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected ? colors.accent : colors.borderStroke,
                  width: 1.1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(cat.emoji, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 6),
                  Text(
                    isTr ? cat.labelTr : cat.labelEn,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : colors.primaryText,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class UserGuideSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final AppThemeColors colors;
  final Widget? trailing;

  const UserGuideSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colors,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: colors.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.secondaryTextAlt,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class UserGuideEmptyState extends StatelessWidget {
  final String searchQuery;
  final AppThemeColors colors;
  final bool isTr;
  final VoidCallback onResetFilters;

  const UserGuideEmptyState({
    super.key,
    required this.searchQuery,
    required this.colors,
    required this.isTr,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 40, color: colors.secondaryTextAlt),
          const SizedBox(height: 10),
          Text(
            isTr
                ? '"$searchQuery" için eşleşen rehber maddesi bulunamadı.'
                : 'No guide topics matched "$searchQuery".',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isTr
                ? 'Farklı bir kelime deneyin veya tüm kategorileri görüntülemek için filtreyi sıfırlayın.'
                : 'Try another keyword or reset the filter to browse all categories.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              HapticService.selectionClick();
              onResetFilters();
            },
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(isTr ? 'Aramayı & Filtreyi Sıfırla' : 'Reset Search & Filter'),
          ),
        ],
      ),
    );
  }
}
