import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/share_card_data_helper.dart';

class QuotePickerFilterBar extends StatelessWidget {
  final bool isDark;
  final int filteredCount;
  final SpiritualQuoteType? selectedTypeFilter;
  final String selectedTopic;
  final ValueChanged<SpiritualQuoteType?> onSelectTypeFilter;
  final ValueChanged<String> onSelectTopic;

  const QuotePickerFilterBar({
    super.key,
    required this.isDark,
    required this.filteredCount,
    required this.selectedTypeFilter,
    required this.selectedTopic,
    required this.onSelectTypeFilter,
    required this.onSelectTopic,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _QuoteTypeFilterChip(
                label: 'Tümü ($filteredCount)',
                isSelected: selectedTypeFilter == null,
                onTap: () => onSelectTypeFilter(null),
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _QuoteTypeFilterChip(
                label: '📖 Sadece Ayetler',
                isSelected: selectedTypeFilter == SpiritualQuoteType.ayet,
                onTap: () => onSelectTypeFilter(SpiritualQuoteType.ayet),
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _QuoteTypeFilterChip(
                label: '📜 Sadece Hadisler',
                isSelected: selectedTypeFilter == SpiritualQuoteType.hadis,
                onTap: () => onSelectTypeFilter(SpiritualQuoteType.hadis),
                isDark: isDark,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: ShareCardDataHelper.topicCategories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, index) {
              final cat = ShareCardDataHelper.topicCategories[index];
              final isSelected = selectedTopic == cat['id'];
              return _TopicCategoryChip(
                emoji: cat['emoji']!,
                label: cat['label']!,
                isSelected: isSelected,
                isDark: isDark,
                onTap: () => onSelectTopic(cat['id']!),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _QuoteTypeFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  const _QuoteTypeFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.gold500
              : (isDark ? const Color(0xFF1A232E) : const Color(0xFFF2ECE1)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected
                ? Colors.black
                : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
      ),
    );
  }
}

class _TopicCategoryChip extends StatelessWidget {
  final String emoji;
  final String label;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _TopicCategoryChip({
    required this.emoji,
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.gold500.withValues(alpha: 0.22)
              : (isDark ? const Color(0xFF1A232E) : const Color(0xFFF2ECE1)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.gold500 : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? (isDark ? AppColors.gold400 : const Color(0xFF92400E))
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
