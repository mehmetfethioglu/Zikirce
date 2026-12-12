import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class TaklitTagsisTrustBanner extends StatelessWidget {
  final int totalRawRecords;
  final DateTime? lastSyncDate;
  const TaklitTagsisTrustBanner({super.key, required this.totalRawRecords, required this.lastSyncDate});

  String _formatDate(DateTime dt) {
    const m = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
    return '${dt.day} ${m[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: context.isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        border: Border(bottom: BorderSide(color: context.cardBorderColor, width: 0.8)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_rounded, size: 15, color: AppColors.primaryEmerald.withValues(alpha: 0.9)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'T.C. Tarım ve Orman Bakanlığı Resmi Duyuruları ($totalRawRecords Hileli Ürün İlanı)',
              style: TextStyle(color: textSecondary, fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (lastSyncDate != null)
            Text(_formatDate(lastSyncDate!), style: TextStyle(color: textSecondary.withValues(alpha: 0.8), fontSize: 11)),
        ],
      ),
    );
  }
}

class TaklitTagsisFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged, onRiskFilterChanged, onCategorySelected;
  final VoidCallback onClearSearch;
  final String selectedRiskFilter, selectedCategory;
  final int totalCount, hazardCount, fraudCount;
  final List<String> categories;

  const TaklitTagsisFilterBar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.selectedRiskFilter,
    required this.onRiskFilterChanged,
    required this.totalCount,
    required this.hazardCount,
    required this.fraudCount,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: context.cardBorderColor));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            style: TextStyle(color: context.textPrimaryColor, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Marka, firma veya hile ara (örn: at eti, nişasta)...',
              hintStyle: TextStyle(color: context.textSecondaryColor.withValues(alpha: 0.6), fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryMint, size: 20),
              suffixIcon: searchController.text.isNotEmpty ? IconButton(icon: const Icon(Icons.clear_rounded, size: 18), onPressed: onClearSearch) : null,
              filled: true, fillColor: context.surfaceColor, isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              border: border, enabledBorder: border,
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primaryEmerald, width: 1.5)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: context.isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                TaklitTagsisSegmentButton(title: 'Tümü ($totalCount)', value: 'ALL', selectedValue: selectedRiskFilter, color: AppColors.primaryEmerald, onTap: () => onRiskFilterChanged('ALL')),
                TaklitTagsisSegmentButton(title: '🚨 Sağlık ($hazardCount)', value: 'HAZARD', selectedValue: selectedRiskFilter, color: AppColors.dangerRed, onTap: () => onRiskFilterChanged('HAZARD')),
                TaklitTagsisSegmentButton(title: '⚠️ Tağşiş ($fraudCount)', value: 'FRAUD', selectedValue: selectedRiskFilter, color: AppColors.cautionGold, onTap: () => onRiskFilterChanged('FRAUD')),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: SizedBox(
            height: 32,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (_, i) => _CategoryChip(label: categories[i], isSelected: selectedCategory == categories[i], onTap: () => onCategorySelected(categories[i])),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _CategoryChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? (isDark ? AppColors.primaryEmerald.withValues(alpha: 0.25) : AppColors.primaryEmerald) : context.surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isSelected ? AppColors.primaryEmerald : context.cardBorderColor.withValues(alpha: 0.8)),
          ),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(color: isSelected ? (isDark ? AppColors.primaryMint : Colors.white) : context.textSecondaryColor, fontSize: 11.5, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
        ),
      ),
    );
  }
}

class TaklitTagsisSegmentButton extends StatelessWidget {
  final String title, value, selectedValue;
  final Color color;
  final VoidCallback onTap;
  const TaklitTagsisSegmentButton({super.key, required this.title, required this.value, required this.selectedValue, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final isSelected = selectedValue == value;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180), curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? (isDark ? const Color(0xFF0F172A) : Colors.white) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08), blurRadius: 4, offset: const Offset(0, 1))] : null,
          ),
          alignment: Alignment.center,
          child: Text(title, style: TextStyle(color: isSelected ? (isDark ? Colors.white : color) : context.textSecondaryColor, fontSize: 11.5, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}

class TaklitTagsisEmptyState extends StatelessWidget {
  final VoidCallback onResetFilters;
  const TaklitTagsisEmptyState({super.key, required this.onResetFilters});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 48, color: AppColors.primaryEmerald.withValues(alpha: 0.8)),
            const SizedBox(height: 12),
            Text('Aramanızla eşleşen kara liste kaydı bulunamadı.', textAlign: TextAlign.center, style: TextStyle(color: context.textPrimaryColor, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('Filtreleri sıfırlayarak tüm listeyi görüntüleyebilirsiniz.', textAlign: TextAlign.center, style: TextStyle(color: context.textSecondaryColor, fontSize: 12)),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: onResetFilters, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Filtreleri Temizle'), style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
          ],
        ),
      ),
    );
  }
}
