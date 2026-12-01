import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Expandable virtue & meaning section (inline for ultraCompact, scrollable otherwise).
class ZikirVakurVirtuePanel extends StatelessWidget {
  final String virtueTitle;
  final String virtueText;
  final bool isExpanded;
  final bool isCompact;
  final bool isUltraCompact;

  const ZikirVakurVirtuePanel({
    super.key,
    required this.virtueTitle,
    required this.virtueText,
    required this.isExpanded,
    required this.isCompact,
    required this.isUltraCompact,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    if (!isExpanded) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                l10n.isTurkish ? 'Fazileti ve mânâsı' : 'Meaning & virtues',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: colors.tertiaryText,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: colors.tertiaryText,
            ),
          ],
        ),
      );
    }

    final header = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            virtueTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: colors.accent,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          Icons.keyboard_arrow_up_rounded,
          size: 16,
          color: colors.tertiaryText,
        ),
      ],
    );

    final bodyText = Text(
      virtueText,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: isUltraCompact ? 12.5 : 13.0,
        height: isUltraCompact ? 1.45 : 1.5,
        color: colors.secondaryTextAlt,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
          height: isCompact ? 10 : 16,
          thickness: 0.7,
          color: colors.borderStroke.withValues(alpha: 0.7),
        ),
        header,
        const SizedBox(height: 6),
        if (isUltraCompact)
          bodyText
        else
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: bodyText,
            ),
          ),
      ],
    );
  }
}
