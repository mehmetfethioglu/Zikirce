import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/meal_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import 'mushaf_reading_mode.dart';
import 'tafseer_bottom_sheet.dart';

/// Hızlı Meâl Kaynağı ve Okunuş (Transkripsiyon) seçim alt çekmecesi.
void showMushafQuickMealPickerSheet(BuildContext context, WidgetRef ref) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: isDark ? const Color(0xFF15191C) : const Color(0xFFFDFBF7),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _QuickMealPickerBody(isDark: isDark, hostRef: ref),
  );
}

class _QuickMealPickerBody extends ConsumerWidget {
  final bool isDark;
  final WidgetRef hostRef;

  const _QuickMealPickerBody({required this.isDark, required this.hostRef});

  @override
  Widget build(BuildContext context, WidgetRef sheetRef) {
    final textColor =
        isDark ? const Color(0xFFF1ECE1) : const Color(0xFF2B2118);
    final subColor = isDark ? const Color(0xFFA59E92) : const Color(0xFF6B5848);
    final accentColor =
        isDark ? const Color(0xFFD4AF37) : const Color(0xFFA64B2A);
    final activeId = sheetRef.watch(activeMealSourceProvider);
    final showTranslit = sheetRef.watch(showTransliterationProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.translate_rounded, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  'Meâl Kaynağı ve Okunuş Seçimi',
                  style: TextStyle(fontFamily: 'Outfit', fontSize: 16.5, fontWeight: FontWeight.w800, color: textColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: accentColor,
              title: Text('Türkçe Okunuş (Latin Transkripsiyon)', style: TextStyle(fontFamily: 'Outfit', fontSize: 14, fontWeight: FontWeight.w700, color: textColor)),
              subtitle: Text('Âyetlerin altında Latin harfli okunuşunu göster', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: subColor)),
              value: showTranslit,
              onChanged: (v) => sheetRef.read(showTransliterationProvider.notifier).toggle(v),
            ),
            const Divider(),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: MealService.availableSources.map((src) {
                  final selected = src.id == activeId;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? accentColor : subColor),
                    title: Text(src.title, style: TextStyle(fontFamily: 'Outfit', fontSize: 14, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: textColor)),
                    subtitle: Text(src.author, style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: subColor)),
                    trailing: Text(src.sizeLabel, style: TextStyle(fontFamily: 'Outfit', fontSize: 11.5, fontWeight: FontWeight.w600, color: accentColor)),
                    onTap: () async {
                      Navigator.of(context).pop();
                      await hostRef.read(activeMealSourceProvider.notifier).setSource(src.id);
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Meâl veya Âyet+Meâl okuma modlarında üstte beliren kontrol çubuğu.
class MushafMealControlToolbar extends ConsumerWidget {
  final QuranPageData pageData;
  final Map<String, String> customMealsByKey;
  final MushafReadingMode mode;
  final MealSourceInfo activeMealInfo;
  final bool isComparing;
  final String mealLayoutStyle;
  final bool isDark;
  final Color tezhipGold;
  final Color headerFooterTextColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const MushafMealControlToolbar({
    super.key,
    required this.pageData,
    required this.customMealsByKey,
    required this.mode,
    required this.activeMealInfo,
    required this.isComparing,
    required this.mealLayoutStyle,
    required this.isDark,
    required this.tezhipGold,
    required this.headerFooterTextColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final barBg = isDark ? const Color(0xFF161A20) : const Color(0xFFF4EDE0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(bottom: BorderSide(color: tezhipGold.withValues(alpha: 0.35), width: 1.0)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _ToolbarChip(
              icon: Icons.auto_stories_rounded,
              label: activeMealInfo.shortTitle,
              trailingIcon: Icons.keyboard_arrow_down_rounded,
              bgColor: tezhipGold.withValues(alpha: 0.14),
              borderColor: tezhipGold.withValues(alpha: 0.38),
              iconColor: headerFooterTextColor,
              textColor: primaryTextColor,
              onTap: () => showMushafQuickMealPickerSheet(context, ref),
            ),
            const SizedBox(width: 8),
            _ToolbarChip(
              icon: Icons.compare_arrows_rounded,
              label: isComparing ? 'Karşılaştırma Açık' : 'Meâl Karşılaştır',
              bgColor: isComparing ? headerFooterTextColor : Colors.transparent,
              borderColor: isComparing ? headerFooterTextColor : tezhipGold.withValues(alpha: 0.35),
              iconColor: isComparing ? Colors.white : secondaryTextColor,
              textColor: isComparing ? Colors.white : secondaryTextColor,
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(isMealComparisonEnabledProvider.notifier).state = !isComparing;
              },
            ),
            if (mode == MushafReadingMode.mealOnly && !isComparing) ...[
              const SizedBox(width: 8),
              _ToolbarChip(
                icon: mealLayoutStyle == 'book' ? Icons.auto_stories_rounded : Icons.view_agenda_outlined,
                label: mealLayoutStyle == 'book' ? 'Akıcı Kitap Modu' : 'Detaylı Kart Modu',
                bgColor: mealLayoutStyle == 'book' ? tezhipGold.withValues(alpha: 0.20) : Colors.transparent,
                borderColor: tezhipGold.withValues(alpha: 0.35),
                iconColor: headerFooterTextColor,
                textColor: primaryTextColor,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref.read(mealLayoutStyleProvider.notifier).setStyle(mealLayoutStyle == 'book' ? 'card' : 'book');
                },
              ),
            ],
            const SizedBox(width: 8),
            _ToolbarChip(
              icon: Icons.menu_book_rounded,
              label: 'Tefsir Oku',
              bgColor: Colors.transparent,
              borderColor: tezhipGold.withValues(alpha: 0.35),
              iconColor: headerFooterTextColor,
              textColor: secondaryTextColor,
              onTap: () => _openFirstAyahTafseer(context),
            ),
          ],
        ),
      ),
    );
  }

  void _openFirstAyahTafseer(BuildContext context) {
    if (pageData.quranAyats.isEmpty) return;
    final first = pageData.quranAyats.first;
    final key = '${first.sureId}:${first.ayetId}';
    final meal = customMealsByKey[key] ??
        pageData.mealAyats.cast<MealAyatModel?>().firstWhere(
              (m) => m?.sureId == first.sureId && m?.ayetId == first.ayetId,
              orElse: () => null,
            )?.ayetText ??
        '';
    TafseerBottomSheet.show(context, ayat: first, mealText: meal, initialTab: 0);
  }
}

class _ToolbarChip extends StatelessWidget {
  final IconData icon;
  final IconData? trailingIcon;
  final String label;
  final Color bgColor;
  final Color borderColor;
  final Color iconColor;
  final Color textColor;
  final VoidCallback onTap;

  const _ToolbarChip({
    required this.icon,
    this.trailingIcon,
    required this.label,
    required this.bgColor,
    required this.borderColor,
    required this.iconColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontFamily: 'Outfit', fontSize: 12, fontWeight: FontWeight.w700, color: textColor)),
            if (trailingIcon != null) ...[
              const SizedBox(width: 3),
              Icon(trailingIcon, size: 16, color: iconColor),
            ],
          ],
        ),
      ),
    );
  }
}
