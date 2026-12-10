import 'package:flutter/material.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../domain/home_quick_card_id.dart';
import 'home_quick_card_meta.dart';

/// Row widget for an active quick card with drag handle and remove action.
class ActiveQuickCardRow extends StatelessWidget {
  final HomeQuickCardId id;
  final int index;
  final bool canRemove;
  final bool isTr;
  final AppThemeColors colors;
  final VoidCallback onRemove;

  const ActiveQuickCardRow({
    super.key,
    required this.id,
    required this.index,
    required this.canRemove,
    required this.isTr,
    required this.colors,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final meta = homeQuickCardMetaOf(id);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Icon(
                Icons.drag_handle_rounded,
                size: 20,
                color: colors.secondaryTextAlt,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(meta.icon, size: 18, color: colors.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  meta.fullTitle(isTr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryText,
                  ),
                ),
                Text(
                  meta.description(isTr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.secondaryTextAlt,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('quick_card_toggle_${id.storageKey}'),
            onPressed: canRemove ? onRemove : null,
            tooltip: canRemove
                ? (isTr ? 'Kaldır' : 'Remove')
                : (isTr
                    ? 'En az 1 kart seçili olmalıdır'
                    : 'At least 1 card must stay selected'),
            icon: Icon(
              Icons.remove_circle_outline_rounded,
              size: 21,
              color: canRemove
                  ? const Color(0xFFEF4444)
                  : colors.secondaryTextAlt.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// Row widget for an unselected quick card that can be added to the ribbon.
class AvailableQuickCardRow extends StatelessWidget {
  final HomeQuickCardId id;
  final bool isTr;
  final AppThemeColors colors;
  final VoidCallback onAdd;

  const AvailableQuickCardRow({
    super.key,
    required this.id,
    required this.isTr,
    required this.colors,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final meta = homeQuickCardMetaOf(id);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key('quick_card_toggle_${id.storageKey}'),
          onTap: onAdd,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(meta.icon, size: 18, color: colors.accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        meta.fullTitle(isTr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.primaryText,
                        ),
                      ),
                      Text(
                        meta.description(isTr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.secondaryTextAlt,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.add_circle_outline_rounded,
                  size: 22,
                  color: colors.accent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
