import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';

const Color kFiqhEmeraldColor = Color(0xFF10B981);

class FiqhProgressBanner extends StatelessWidget {
  final AppThemeColors colors;
  final int completedCount;
  final int totalCount;
  final double progressRatio;
  final bool isLoadingProgress;

  const FiqhProgressBanner({
    super.key,
    required this.colors,
    required this.completedCount,
    required this.totalCount,
    required this.progressRatio,
    required this.isLoadingProgress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  color: colors.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '32 Farz Tamamlama Durumu',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    Text(
                      '$completedCount / $totalCount farz okundu (${(progressRatio * 100).toInt()}%)',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ],
                ),
              ),
              if (completedCount == totalCount && totalCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kFiqhEmeraldColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '🏆 Tamamlandı',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: kFiqhEmeraldColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: isLoadingProgress ? 0 : progressRatio,
              minHeight: 8,
              backgroundColor: colors.borderStroke.withValues(alpha: 0.4),
              valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class FiqhSearchBar extends StatelessWidget {
  final AppThemeColors colors;
  final TextEditingController controller;
  final String searchQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const FiqhSearchBar({
    super.key,
    required this.colors,
    required this.controller,
    required this.searchQuery,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(fontSize: 14, color: colors.primaryText),
        decoration: InputDecoration(
          hintText: 'Farz, şart veya fıkhi konu ara...',
          hintStyle: TextStyle(
            fontSize: 13,
            color: colors.secondaryTextAlt.withValues(alpha: 0.6),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: colors.secondaryTextAlt,
            size: 20,
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.clear_rounded,
                    color: colors.secondaryTextAlt,
                    size: 18,
                  ),
                  onPressed: onClear,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}

class FiqhCategoryFilterRow extends StatelessWidget {
  final AppThemeColors colors;
  final String selectedCategoryName;
  final ValueChanged<String> onSelectCategory;

  const FiqhCategoryFilterRow({
    super.key,
    required this.colors,
    required this.selectedCategoryName,
    required this.onSelectCategory,
  });

  static const List<String> categories = [
    'Tümü',
    'İman',
    'İslam',
    'Abdest',
    'Gusül',
    'Teyemmüm',
    'Namaz Şartları',
    'Namaz Rükünleri',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final cat = categories[idx];
          final isSelected = selectedCategoryName == cat;
          return InkWell(
            onTap: () {
              HapticService.selectionClick();
              onSelectCategory(cat);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? colors.accent : colors.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? colors.accent : colors.borderStroke,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                cat,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : colors.primaryText,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class FiqhEmptySearchState extends StatelessWidget {
  final AppThemeColors colors;

  const FiqhEmptySearchState({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: colors.secondaryTextAlt.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Aramanıza uygun farz veya konu bulunamadı.',
              style: TextStyle(color: colors.secondaryTextAlt, fontSize: 13.5),
            ),
          ],
        ),
      ),
    );
  }
}
