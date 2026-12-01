import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/farz_knowledge_item.dart';
import 'fiqh_library_controls.dart';

class FarzKnowledgeCard extends StatelessWidget {
  final AppThemeColors colors;
  final FarzKnowledgeItem item;
  final bool isRead;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleRead;
  final VoidCallback? onStartQuiz;

  const FarzKnowledgeCard({
    super.key,
    required this.colors,
    required this.item,
    required this.isRead,
    required this.onOpenDetail,
    required this.onToggleRead,
    this.onStartQuiz,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isRead
              ? colors.accent.withValues(alpha: 0.3)
              : colors.borderStroke,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            offset: const Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      child: InkWell(
        onTap: onOpenDetail,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FarzCardHeader(
                colors: colors,
                item: item,
                isRead: isRead,
                onToggleRead: onToggleRead,
              ),
              const SizedBox(height: 8),
              _FarzCardTitleRow(colors: colors, item: item),
              const SizedBox(height: 6),
              Text(
                item.notificationSummary,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: colors.secondaryTextAlt,
                ),
              ),
              const SizedBox(height: 10),
              _FarzCardFooter(
                colors: colors,
                sourceCitation: item.sourceCitation,
                onStartQuiz: onStartQuiz,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FarzCardHeader extends StatelessWidget {
  final AppThemeColors colors;
  final FarzKnowledgeItem item;
  final bool isRead;
  final VoidCallback onToggleRead;

  const _FarzCardHeader({
    required this.colors,
    required this.item,
    required this.isRead,
    required this.onToggleRead,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'FARZ #${item.id} • ${item.category.shortName.toUpperCase()}',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: colors.accent,
              letterSpacing: 0.4,
            ),
          ),
        ),
        const Spacer(),
        IconButton(
          icon: Icon(
            isRead
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isRead
                ? kFiqhEmeraldColor
                : colors.secondaryTextAlt.withValues(alpha: 0.4),
            size: 22,
          ),
          onPressed: onToggleRead,
          tooltip: isRead ? 'Okundu' : 'Okundu olarak işaretle',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}

class _FarzCardTitleRow extends StatelessWidget {
  final AppThemeColors colors;
  final FarzKnowledgeItem item;

  const _FarzCardTitleRow({required this.colors, required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            item.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
        ),
        if (item.term.isNotEmpty) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              item.term,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: colors.secondaryTextAlt,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FarzCardFooter extends StatelessWidget {
  final AppThemeColors colors;
  final String sourceCitation;
  final VoidCallback? onStartQuiz;

  const _FarzCardFooter({
    required this.colors,
    required this.sourceCitation,
    this.onStartQuiz,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.menu_book_rounded,
          size: 13,
          color: colors.secondaryTextAlt.withValues(alpha: 0.8),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            sourceCitation,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: colors.secondaryTextAlt.withValues(alpha: 0.8),
            ),
          ),
        ),
        if (onStartQuiz != null) ...[
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              HapticService.selectionClick();
              onStartQuiz!();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Kendini Sına',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: colors.accent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          'İlmihali Oku →',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: colors.accent,
          ),
        ),
      ],
    );
  }
}
