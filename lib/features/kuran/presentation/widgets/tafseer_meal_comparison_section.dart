import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/meal_service.dart';

/// Comparative Turkish meal viewer with source filters and transliteration.
class TafseerMealComparisonSection extends ConsumerWidget {
  final bool isLoadingComparative;
  final List<MealComparisonEntry> comparativeMeals;
  final String? transliterationText;
  final Color textColor;
  final Color subTextColor;
  final Color accentColor;
  final Color cardBg;
  final double fontSize;
  final Future<void> Function() onMealsChanged;
  final void Function({String? customMealText, String? customAuthor}) onShareMeal;

  const TafseerMealComparisonSection({
    super.key,
    required this.isLoadingComparative,
    required this.comparativeMeals,
    required this.transliterationText,
    required this.textColor,
    required this.subTextColor,
    required this.accentColor,
    required this.cardBg,
    required this.fontSize,
    required this.onMealsChanged,
    required this.onShareMeal,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedSources = ref.watch(comparisonMealSourcesProvider);
    final showTranslit = ref.watch(showTransliterationProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'KARŞILAŞTIRILACAK MEÂLLER',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: subTextColor,
              ),
            ),
            const Spacer(),
            FilterChip(
              selected: showTranslit,
              showCheckmark: false,
              selectedColor: accentColor.withValues(alpha: 0.18),
              backgroundColor: cardBg,
              label: Text(
                'Türkçe Okunuş',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: showTranslit ? accentColor : subTextColor,
                ),
              ),
              onSelected: (val) async {
                await ref.read(showTransliterationProvider.notifier).toggle(val);
                await onMealsChanged();
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        _MealSourceChipsWrap(
          selectedSources: selectedSources,
          accentColor: accentColor,
          cardBg: cardBg,
          textColor: textColor,
          subTextColor: subTextColor,
          onToggleSource: (sourceId) async {
            await ref
                .read(comparisonMealSourcesProvider.notifier)
                .toggleSource(sourceId);
            await onMealsChanged();
          },
        ),
        const SizedBox(height: 16),
        if (showTranslit &&
            transliterationText != null &&
            transliterationText!.isNotEmpty) ...[
          _TransliterationBannerCard(
            text: transliterationText!,
            accentColor: accentColor,
            textColor: textColor,
            fontSize: fontSize,
          ),
          const SizedBox(height: 14),
        ],
        if (isLoadingComparative)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ...comparativeMeals.map(
            (entry) => _ComparativeMealCard(
              entry: entry,
              cardBg: cardBg,
              accentColor: accentColor,
              textColor: textColor,
              subTextColor: subTextColor,
              fontSize: fontSize,
              onShare: () => onShareMeal(
                customMealText: entry.text,
                customAuthor: entry.source.shortTitle,
              ),
            ),
          ),
      ],
    );
  }
}

class _MealSourceChipsWrap extends StatelessWidget {
  final List<String> selectedSources;
  final Color accentColor;
  final Color cardBg;
  final Color textColor;
  final Color subTextColor;
  final Future<void> Function(String sourceId) onToggleSource;

  const _MealSourceChipsWrap({
    required this.selectedSources,
    required this.accentColor,
    required this.cardBg,
    required this.textColor,
    required this.subTextColor,
    required this.onToggleSource,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: MealService.availableSources.map((src) {
        final isSelected = selectedSources.contains(src.id);
        return FilterChip(
          selected: isSelected,
          selectedColor: accentColor,
          checkmarkColor: Colors.white,
          backgroundColor: cardBg,
          side: BorderSide(
            color:
                isSelected ? accentColor : subTextColor.withValues(alpha: 0.22),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          label: Text(
            src.shortTitle,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : textColor,
            ),
          ),
          onSelected: (_) async {
            HapticFeedback.selectionClick();
            await onToggleSource(src.id);
          },
        );
      }).toList(),
    );
  }
}

class _TransliterationBannerCard extends StatelessWidget {
  final String text;
  final Color accentColor;
  final Color textColor;
  final double fontSize;

  const _TransliterationBannerCard({
    required this.text,
    required this.accentColor,
    required this.textColor,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TÜRKÇE OKUNUŞ (TRANSKRİPSİYON)',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: fontSize - 0.5,
              fontStyle: FontStyle.italic,
              height: 1.5,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparativeMealCard extends StatelessWidget {
  final MealComparisonEntry entry;
  final Color cardBg;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final double fontSize;
  final VoidCallback onShare;

  const _ComparativeMealCard({
    required this.entry,
    required this.cardBg,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.fontSize,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: subTextColor.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.source.title,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Bu Meâli Kart Olarak Paylaş',
                visualDensity: VisualDensity.compact,
                onPressed: onShare,
                icon: Icon(
                  Icons.ios_share_rounded,
                  size: 17,
                  color: subTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SelectableText(
            entry.text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: fontSize,
              height: 1.58,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
