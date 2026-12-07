import 'package:flutter/material.dart';

import '../../../../core/guide/hasibu_user_guide_registry.dart';
import '../screens/hasibu_user_guide_page.dart';
import 'hasibu_theme_palette.dart';

/// Üst çubukta yer alan, dokunulduğunda ilgili sayfanın kullanım kılavuzunu açan `i` butonu.
class HasibuGuideInfoButton extends StatelessWidget {
  final String topicId;
  final bool compact;

  const HasibuGuideInfoButton({
    super.key,
    required this.topicId,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final section = HasibuUserGuideRegistry.resolveForTopic(topicId);
    final tooltipText = 'Kullanım Kılavuzu: ${section.title}';

    if (compact) {
      return Tooltip(
        message: tooltipText,
        child: InkWell(
          key: ValueKey('guide_info_button_$topicId'),
          borderRadius: BorderRadius.circular(8),
          onTap: () => showHasibuUserGuidePage(
            context,
            initialTopicId: topicId,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: pal.subtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: pal.border),
            ),
            child: Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: pal.textSecondary,
            ),
          ),
        ),
      );
    }

    return IconButton(
      key: ValueKey('guide_info_button_$topicId'),
      visualDensity: VisualDensity.compact,
      tooltip: tooltipText,
      onPressed: () => showHasibuUserGuidePage(
        context,
        initialTopicId: topicId,
      ),
      icon: Icon(
        Icons.info_outline_rounded,
        size: 20,
        color: pal.textSecondary,
      ),
    );
  }
}

/// Ayarlar > Uygulama & Sürüm Bilgisi altında gösterilen Kullanım Kılavuzu özet kartı.
class HasibuUserGuideQuickCard extends StatelessWidget {
  const HasibuUserGuideQuickCard({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final totalCount = HasibuUserGuideRegistry.allSections.length;

    return Container(
      key: const ValueKey('settings_user_guide_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.menu_book_rounded,
                    size: 18,
                    color: pal.accent,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Kullanım Kılavuzu • $totalCount Sayfa Rehberi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                key: const ValueKey('settings_open_user_guide_button'),
                onPressed: () => showHasibuUserGuidePage(context),
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: const Text('Kılavuzu Aç'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Her sayfada ne var, ne işe yarar ve nasıl kullanılır adım adım anlatılır. Yakında YouTube video rehberleri de eklenecektir.',
            style: TextStyle(
              fontSize: 11.5,
              color: pal.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
