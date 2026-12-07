import 'package:flutter/material.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'hasibu_user_guide_video_banner.dart';

/// Seçili kılavuz bölümünün tüm detaylarını gösteren atomik görünüm.
class HasibuGuideSectionDetailView extends StatelessWidget {
  final HasibuUserGuideSection section;

  const HasibuGuideSectionDetailView({
    super.key,
    required this.section,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GuideHeroHeader(section: section),
        const SizedBox(height: 12),
        _GuideBulletCard(
          cardKey: const ValueKey('guide_section_what_is_here'),
          icon: Icons.view_list_rounded,
          accent: const Color(0xFF0284C7),
          title: 'Bu Sayfada Ne Var?',
          items: section.whatIsHere,
        ),
        const SizedBox(height: 12),
        _GuidePurposeCard(purpose: section.purpose),
        const SizedBox(height: 12),
        _GuideStepsCard(steps: section.howToUseSteps),
        if (section.tips.isNotEmpty) ...[
          const SizedBox(height: 12),
          _GuideBulletCard(
            cardKey: const ValueKey('guide_section_tips'),
            icon: Icons.tips_and_updates_outlined,
            accent: const Color(0xFF059669),
            title: 'İpuçları',
            items: section.tips,
          ),
        ],
        const SizedBox(height: 12),
        HasibuGuideVideoBanner(videos: section.youtubeVideos),
      ],
    );
  }
}

class _GuideHeroHeader extends StatelessWidget {
  final HasibuUserGuideSection section;

  const _GuideHeroHeader({required this.section});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      key: ValueKey('guide_detail_header_${section.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pal.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              hasibuGuideIconForTopic(section.id),
              color: pal.accent,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: pal.subtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: pal.border),
                  ),
                  child: Text(
                    section.category.label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: pal.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  section.title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  section.shortSummary,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: pal.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuidePurposeCard extends StatelessWidget {
  final String purpose;

  const _GuidePurposeCard({required this.purpose});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      key: const ValueKey('guide_section_purpose'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HasibuGuideHeadingRow(
            icon: Icons.lightbulb_outline_rounded,
            accent: Color(0xFFD97706),
            title: 'Ne İşe Yarar?',
          ),
          const SizedBox(height: 8),
          Text(
            purpose,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: pal.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideBulletCard extends StatelessWidget {
  final Key cardKey;
  final IconData icon;
  final Color accent;
  final String title;
  final List<String> items;

  const _GuideBulletCard({
    required this.cardKey,
    required this.icon,
    required this.accent,
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      key: cardKey,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HasibuGuideHeadingRow(icon: icon, accent: accent, title: title),
          const SizedBox(height: 10),
          for (var i = 0; i < items.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    items[i],
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: pal.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (i < items.length - 1) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _GuideStepsCard extends StatelessWidget {
  final List<String> steps;

  const _GuideStepsCard({required this.steps});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      key: const ValueKey('guide_section_how_to_use'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HasibuGuideHeadingRow(
            icon: Icons.route_rounded,
            accent: pal.accent,
            title: 'Nasıl Kullanılır?',
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < steps.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: pal.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: pal.accent,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    steps[i],
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: pal.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (i < steps.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
