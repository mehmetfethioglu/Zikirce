import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/theme/app_theme_colors.dart';

class WhatsNewChangelogCard extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final String lang;
  final ChangelogItem item;
  final bool isDark;

  const WhatsNewChangelogCard({
    super.key,
    required this.colors,
    required this.l10n,
    required this.lang,
    required this.item,
    required this.isDark,
  });

  ({Color color, String label}) _resolveTagMeta() {
    switch (item.type) {
      case ChangelogType.newFeature:
        return (
          color: const Color(0xFF10B981),
          label: l10n.translate('Changelog_TagNew'),
        );
      case ChangelogType.improvement:
        return (
          color: const Color(0xFF3B82F6),
          label: l10n.translate('Changelog_TagImprovement'),
        );
      case ChangelogType.bugFix:
        return (
          color: const Color(0xFFF59E0B),
          label: l10n.translate('Changelog_TagBugFix'),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tag = _resolveTagMeta();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.borderStroke.withValues(alpha: isDark ? 0.35 : 0.6),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tag.color.withValues(alpha: isDark ? 0.15 : 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: tag.color.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Icon(item.icon, color: tag.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ChangelogTagChip(
                  tagColor: tag.color,
                  tagLabel: tag.label,
                  isDark: isDark,
                ),
                const SizedBox(height: 5),
                Text(
                  item.getTitle(lang),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryText,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.getDescription(lang),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: colors.secondaryText,
                    height: 1.35,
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

class _ChangelogTagChip extends StatelessWidget {
  final Color tagColor;
  final String tagLabel;
  final bool isDark;

  const _ChangelogTagChip({
    required this.tagColor,
    required this.tagLabel,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: tagColor.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        tagLabel,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: tagColor,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
