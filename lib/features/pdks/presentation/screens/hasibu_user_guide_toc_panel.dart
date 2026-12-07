import 'package:flutter/material.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/guide/hasibu_user_guide_registry.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'hasibu_user_guide_video_banner.dart';

/// Kullanım Kılavuzu arama kutusu ve kategorili sayfa dizini paneli.
class HasibuGuideTocPanel extends StatelessWidget {
  final TextEditingController searchController;
  final List<HasibuUserGuideSection> sections;
  final String selectedId;
  final VoidCallback onSearchChanged;
  final ValueChanged<String> onSelectTopic;

  const HasibuGuideTocPanel({
    super.key,
    required this.searchController,
    required this.sections,
    required this.selectedId,
    required this.onSearchChanged,
    required this.onSelectTopic,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final grouped = HasibuUserGuideRegistry.groupByCategory(sections);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: _GuideSearchField(
            controller: searchController,
            onChanged: onSearchChanged,
          ),
        ),
        Expanded(
          child: grouped.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Aramanızla eşleşen kılavuz başlığı bulunamadı.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: pal.textSecondary,
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 16),
                  children: [
                    for (final entry in grouped.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
                        child: Text(
                          entry.key.label.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: pal.textSecondary,
                          ),
                        ),
                      ),
                      for (final section in entry.value) ...[
                        _GuideTocItem(
                          section: section,
                          isSelected: section.id == selectedId,
                          onTap: () => onSelectTopic(section.id),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _GuideSearchField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _GuideSearchField({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const ValueKey('guide_search_field'),
      controller: controller,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Sayfa veya özellik ara...',
        prefixIcon: const Icon(Icons.search_rounded, size: 18),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Aramayı Temizle',
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
                icon: const Icon(Icons.close_rounded, size: 17),
              ),
      ),
    );
  }
}

class _GuideTocItem extends StatelessWidget {
  final HasibuUserGuideSection section;
  final bool isSelected;
  final VoidCallback onTap;

  const _GuideTocItem({
    required this.section,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Material(
      color: isSelected
          ? pal.accent.withValues(alpha: 0.12)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: ValueKey('guide_toc_item_${section.id}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? Border.all(color: pal.accent.withValues(alpha: 0.42))
                : null,
          ),
          child: Row(
            children: [
              Icon(
                hasibuGuideIconForTopic(section.id),
                size: 17,
                color: isSelected ? pal.accent : pal.textSecondary,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  section.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? pal.textPrimary : pal.textSecondary,
                  ),
                ),
              ),
              if (section.hasVideos) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.play_circle_outline_rounded,
                  size: 15,
                  color: Color(0xFFDC2626),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
