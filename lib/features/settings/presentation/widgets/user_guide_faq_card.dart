import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/user_guide_models.dart';

class UserGuideFaqCard extends StatelessWidget {
  final FaqGuideItem faq;
  final AppThemeColors colors;
  final bool isTr;
  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback onActionTap;

  const UserGuideFaqCard({
    super.key,
    required this.faq,
    required this.colors,
    required this.isTr,
    required this.isExpanded,
    required this.onToggle,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded
              ? colors.accent.withValues(alpha: 0.4)
              : colors.borderStroke,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              HapticService.selectionClick();
              onToggle();
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  Icon(faq.icon, size: 20, color: colors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isTr ? faq.questionTr : faq.questionEn,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.primaryText,
                      ),
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: colors.secondaryTextAlt,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: colors.borderStroke),
            _FaqCardBody(
              faq: faq,
              colors: colors,
              isTr: isTr,
              onActionTap: onActionTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _FaqCardBody extends StatelessWidget {
  final FaqGuideItem faq;
  final AppThemeColors colors;
  final bool isTr;
  final VoidCallback onActionTap;

  const _FaqCardBody({
    required this.faq,
    required this.colors,
    required this.isTr,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isTr ? faq.answerTr : faq.answerEn,
            style: TextStyle(
              fontSize: 12.2,
              height: 1.45,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onActionTap,
              style: TextButton.styleFrom(
                foregroundColor: colors.accent,
                backgroundColor: colors.accent.withValues(alpha: 0.1),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: Icon(faq.icon, size: 15),
              label: Text(
                isTr ? faq.actionLabelTr : faq.actionLabelEn,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
