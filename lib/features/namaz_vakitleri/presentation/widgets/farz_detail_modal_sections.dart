import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/farz_knowledge_item.dart';
import 'fiqh_library_controls.dart';

class FarzDetailHeader extends StatelessWidget {
  final AppThemeColors colors;
  final FarzKnowledgeItem item;
  final String? prayerName;
  final VoidCallback onShare;
  final VoidCallback onClose;

  const FarzDetailHeader({
    super.key,
    required this.colors,
    required this.item,
    required this.prayerName,
    required this.onShare,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (prayerName != null && prayerName!.trim().isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: kFiqhEmeraldColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '🕌 ${prayerName!.trim()} Vakti',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: kFiqhEmeraldColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'FARZ #${item.id} • ${item.category.displayName}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colors.accent,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.share_outlined, color: colors.primaryText, size: 20),
            onPressed: onShare,
            tooltip: 'Metni Kopyala / Paylaş',
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, color: colors.primaryText, size: 22),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class FarzDetailBottomBar extends StatelessWidget {
  final AppThemeColors colors;
  final bool isRead;
  final VoidCallback onToggleRead;
  final VoidCallback? onStartQuiz;

  const FarzDetailBottomBar({
    super.key,
    required this.colors,
    required this.isRead,
    required this.onToggleRead,
    this.onStartQuiz,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onToggleRead,
                icon: Icon(
                  isRead
                      ? Icons.check_circle_rounded
                      : Icons.check_circle_outline_rounded,
                  color: isRead ? kFiqhEmeraldColor : colors.accent,
                  size: 18,
                ),
                label: Text(
                  isRead ? 'Okundu' : 'Okundu İşaretle',
                  style: TextStyle(
                    color: isRead ? kFiqhEmeraldColor : colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(
                    color: isRead ? kFiqhEmeraldColor : colors.accent,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            if (onStartQuiz != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onStartQuiz,
                  icon: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                  label: const Text(
                    'Kendini Sına',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
