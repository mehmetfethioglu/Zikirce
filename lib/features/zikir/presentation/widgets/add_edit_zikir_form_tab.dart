import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import 'zikir_form_shared_widgets.dart';

class AddEditZikirFormTab extends ConsumerWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final TextEditingController nameController;
  final TextEditingController targetController;
  final TextEditingController arabicController;
  final List<int> quickTargets;
  final List<String> categories;
  final String selectedCategory;
  final bool isFavorite;
  final ValueChanged<int> onQuickTargetTap;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<bool> onFavoriteChanged;

  const AddEditZikirFormTab({
    super.key,
    required this.colors,
    required this.l10n,
    required this.nameController,
    required this.targetController,
    required this.arabicController,
    required this.quickTargets,
    required this.categories,
    required this.selectedCategory,
    required this.isFavorite,
    required this.onQuickTargetTap,
    required this.onCategoryChanged,
    required this.onFavoriteChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AddEditNameAndTargetSection(
          colors: colors,
          l10n: l10n,
          nameController: nameController,
          targetController: targetController,
          quickTargets: quickTargets,
          onQuickTargetTap: onQuickTargetTap,
        ),
        const SizedBox(height: 12),
        _AddEditCategoryAndArabicSection(
          colors: colors,
          l10n: l10n,
          categories: categories,
          selectedCategory: selectedCategory,
          arabicController: arabicController,
          arabicFont: arabicFont,
          isBoldArabic: isBoldArabic,
          onCategoryChanged: onCategoryChanged,
        ),
        const SizedBox(height: 12),
        ZikirFavoriteToggleCard(
          colors: colors,
          isTurkish: l10n.isTurkish,
          isFavorite: isFavorite,
          onChanged: onFavoriteChanged,
        ),
        const SizedBox(height: 10),
        ZikirTipBanner(colors: colors, text: l10n.addZikirFilterTip),
      ],
    );
  }
}

class _AddEditNameAndTargetSection extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final TextEditingController nameController;
  final TextEditingController targetController;
  final List<int> quickTargets;
  final ValueChanged<int> onQuickTargetTap;

  const _AddEditNameAndTargetSection({
    required this.colors,
    required this.l10n,
    required this.nameController,
    required this.targetController,
    required this.quickTargets,
    required this.onQuickTargetTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ZikirFormLabel(
          text: l10n.isTurkish ? 'Zikir Adı *' : 'Dhikr Name *',
          colors: colors,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: nameController,
          style: TextStyle(color: colors.primaryText, fontSize: 14.5),
          decoration: zikirSheetFieldDecoration(
            colors: colors,
            icon: Icons.bookmark_border_rounded,
            hintText: l10n.addZikirNamePlaceholder,
          ),
        ),
        const SizedBox(height: 12),
        ZikirFormLabel(text: l10n.zikirPageTarget, colors: colors),
        const SizedBox(height: 6),
        TextField(
          controller: targetController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(color: colors.primaryText, fontSize: 14.5),
          decoration: zikirSheetFieldDecoration(
            colors: colors,
            icon: Icons.adjust_rounded,
            hintText: l10n.addZikirTargetPlaceholder,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: quickTargets.map((q) {
            final isCurrent = targetController.text == q.toString();
            return ActionChip(
              label: Text(
                '$q',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                  color: isCurrent ? Colors.white : colors.primaryText,
                ),
              ),
              backgroundColor: isCurrent ? colors.accent : colors.pageBackground,
              side: BorderSide(
                color: isCurrent ? colors.accent : colors.borderStroke,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              onPressed: () {
                HapticService.selectionClick();
                onQuickTargetTap(q);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _AddEditCategoryAndArabicSection extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final List<String> categories;
  final String selectedCategory;
  final TextEditingController arabicController;
  final String arabicFont;
  final bool isBoldArabic;
  final ValueChanged<String> onCategoryChanged;

  const _AddEditCategoryAndArabicSection({
    required this.colors,
    required this.l10n,
    required this.categories,
    required this.selectedCategory,
    required this.arabicController,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.onCategoryChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ZikirFormLabel(
          text: l10n.isTurkish ? 'Kategori' : 'Category',
          colors: colors,
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: selectedCategory,
          dropdownColor: colors.cardBackground,
          style: TextStyle(color: colors.primaryText, fontSize: 14),
          decoration: zikirSheetFieldDecoration(
            colors: colors,
            icon: Icons.category_outlined,
            verticalPadding: 10,
          ),
          items: categories
              .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
              .toList(),
          onChanged: (val) {
            if (val != null) onCategoryChanged(val);
          },
        ),
        const SizedBox(height: 12),
        ZikirFormLabel(
          text: l10n.isTurkish
              ? 'Arapça Metin (İsteğe Bağlı)'
              : 'Arabic Text (Optional)',
          colors: colors,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: arabicController,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: arabicFont,
            fontSize: 20,
            fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
            color: colors.zikirArabicColor,
          ),
          decoration: zikirSheetFieldDecoration(
            colors: colors,
            icon: Icons.menu_book_rounded,
            hintText: l10n.addZikirArabicPlaceholder,
            hintTextDirection: TextDirection.rtl,
            verticalPadding: 10,
            hintStyle: TextStyle(
              fontFamily: arabicFont,
              color: colors.secondaryTextAlt.withValues(alpha: 0.6),
              fontSize: 18,
            ),
          ),
        ),
      ],
    );
  }
}
