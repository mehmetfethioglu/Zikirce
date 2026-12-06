import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

class RecipeFilterSelectionResult {
  final RecipeFilterTab filter;
  final String? region;
  final String? category;

  const RecipeFilterSelectionResult({
    required this.filter,
    required this.region,
    required this.category,
  });
}

class RecipeFilterSheet extends StatefulWidget {
  final RecipeFilterTab initialFilter;
  final String? initialRegion;
  final String? initialCategory;

  const RecipeFilterSheet({
    super.key,
    required this.initialFilter,
    required this.initialRegion,
    required this.initialCategory,
  });

  static Future<RecipeFilterSelectionResult?> show(
    BuildContext context, {
    required RecipeFilterTab initialFilter,
    required String? initialRegion,
    required String? initialCategory,
  }) {
    return showModalBottomSheet<RecipeFilterSelectionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RecipeFilterSheet(
        initialFilter: initialFilter,
        initialRegion: initialRegion,
        initialCategory: initialCategory,
      ),
    );
  }

  @override
  State<RecipeFilterSheet> createState() => _RecipeFilterSheetState();
}

class _RecipeFilterSheetState extends State<RecipeFilterSheet> {
  late RecipeFilterTab _filter;
  String? _region;
  String? _category;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _region = widget.initialRegion;
    _category = widget.initialCategory;
  }

  void _resetDraft() {
    setState(() {
      _filter = RecipeFilterTab.all;
      _region = null;
      _category = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final homeClassics = TurkishRegionRegistry.findById(
      TurkishRegionRegistry.tumTurkiye,
    );
    final regions = <TurkishRegionMeta>[
      ...TurkishRegionRegistry.sevenRegions,
      ?homeClassics,
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: context.textSecondaryColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.tune_rounded, color: AppColors.primaryEmerald, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tarif Filtreleri',
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: _resetDraft,
                child: const Text(
                  'Sıfırla',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FilterSectionTitle('Görünüm & Öncelik'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: RecipeFilterTab.values.map((tab) {
                      return _ModalSelectChip(
                        label: tab.label,
                        selected: _filter == tab,
                        accent: AppColors.primaryEmerald,
                        onTap: () => setState(() => _filter = tab),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const _FilterSectionTitle('Yöre / Bölge'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _ModalSelectChip(
                        label: '🗺️ Tümü',
                        selected: _region == null,
                        accent: AppColors.cautionGold,
                        onTap: () => setState(() => _region = null),
                      ),
                      ...regions.map((region) {
                        final selected = _region == region.id;
                        return _ModalSelectChip(
                          label: '${region.emoji} ${region.shortLabel}',
                          selected: selected,
                          accent: AppColors.cautionGold,
                          onTap: () => setState(
                            () => _region = selected ? null : region.id,
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _FilterSectionTitle('Yemek Kategorisi'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _ModalSelectChip(
                        label: '🍽️ Tümü',
                        selected: _category == null,
                        accent: AppColors.primaryMint,
                        onTap: () => setState(() => _category = null),
                      ),
                      ...RecipeCategoryRegistry.categories.map((cat) {
                        final selected = _category == cat.id;
                        return _ModalSelectChip(
                          label: '${cat.emoji} ${cat.shortLabel}',
                          selected: selected,
                          accent: AppColors.primaryMint,
                          onTap: () => setState(
                            () => _category = selected ? null : cat.id,
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(
                  RecipeFilterSelectionResult(
                    filter: _filter,
                    region: _region,
                    category: _category,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryEmerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Sonuçları Göster',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSectionTitle extends StatelessWidget {
  final String text;
  const _FilterSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: context.textSecondaryColor,
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _ModalSelectChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ModalSelectChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.18)
              : context.subtleSurfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : context.cardBorderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? accent : context.textPrimaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
