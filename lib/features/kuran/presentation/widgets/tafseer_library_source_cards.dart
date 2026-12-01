import 'package:flutter/material.dart';
import '../../../../core/services/meal_service.dart';
import '../../../../core/services/tafseer_service.dart';

/// Card representing an optional offline tafseer package inside library manager.
class TafseerLibrarySourceCard extends StatelessWidget {
  final TafseerSourceInfo source;
  final bool isDownloaded;
  final bool isSelected;
  final double? progress;
  final Color cardBg;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final VoidCallback onTapCard;
  final VoidCallback onRead;
  final VoidCallback onDelete;
  final VoidCallback onDownload;

  const TafseerLibrarySourceCard({
    super.key,
    required this.source,
    required this.isDownloaded,
    required this.isSelected,
    required this.progress,
    required this.cardBg,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.onTapCard,
    required this.onRead,
    required this.onDelete,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTapCard,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? accentColor
                : (isDownloaded
                    ? accentColor.withValues(alpha: 0.35)
                    : subTextColor.withValues(alpha: 0.14)),
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _TafseerSourceInfoColumn(
                source: source,
                isDownloaded: isDownloaded,
                isSelected: isSelected,
                accentColor: accentColor,
                textColor: textColor,
                subTextColor: subTextColor,
              ),
            ),
            const SizedBox(width: 10),
            _TafseerSourceTrailingAction(
              source: source,
              isDownloaded: isDownloaded,
              progress: progress,
              accentColor: accentColor,
              onRead: onRead,
              onDelete: onDelete,
              onDownload: onDownload,
            ),
          ],
        ),
      ),
    );
  }
}

class _TafseerSourceInfoColumn extends StatelessWidget {
  final TafseerSourceInfo source;
  final bool isDownloaded;
  final bool isSelected;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;

  const _TafseerSourceInfoColumn({
    required this.source,
    required this.isDownloaded,
    required this.isSelected,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                source.title,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
            if (isDownloaded)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isSelected ? 'Aktif Tefsir' : 'İndirildi',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${source.author} • ${source.sizeLabel}',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            color: accentColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          source.description,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.4,
            color: subTextColor,
          ),
        ),
      ],
    );
  }
}

class _TafseerSourceTrailingAction extends StatelessWidget {
  final TafseerSourceInfo source;
  final bool isDownloaded;
  final double? progress;
  final Color accentColor;
  final VoidCallback onRead;
  final VoidCallback onDelete;
  final VoidCallback onDownload;

  const _TafseerSourceTrailingAction({
    required this.source,
    required this.isDownloaded,
    required this.progress,
    required this.accentColor,
    required this.onRead,
    required this.onDelete,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    if (progress != null) {
      return SizedBox(
        width: 36,
        height: 36,
        child: CircularProgressIndicator(
          value: progress,
          strokeWidth: 3,
          color: accentColor,
        ),
      );
    }

    if (isDownloaded) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            onPressed: onRead,
            icon: const Icon(Icons.menu_book_rounded, size: 15),
            label: const Text(
              'Oku',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Cihazdan Sil',
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.redAccent,
              size: 20,
            ),
          ),
        ],
      );
    }

    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        backgroundColor: accentColor.withValues(alpha: 0.15),
        foregroundColor: accentColor,
      ),
      onPressed: onDownload,
      icon: const Icon(Icons.download_rounded, size: 18),
      label: Text(
        'İndir (${source.sizeLabel})',
        style: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Card representing a selectable Turkish meal source inside library manager.
class MealLibrarySourceCard extends StatelessWidget {
  final MealSourceInfo source;
  final bool isDownloaded;
  final bool isActive;
  final double? progress;
  final Color cardBg;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final VoidCallback onSelect;
  final VoidCallback onDownload;

  const MealLibrarySourceCard({
    super.key,
    required this.source,
    required this.isDownloaded,
    required this.isActive,
    required this.progress,
    required this.cardBg,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.onSelect,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? accentColor : subTextColor.withValues(alpha: 0.14),
          width: isActive ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onSelect,
            icon: Icon(
              isActive
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: isActive ? accentColor : subTextColor.withValues(alpha: 0.5),
              size: 22,
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: onSelect,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.title,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    source.description,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      color: subTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (progress != null)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (!isDownloaded)
            IconButton(
              tooltip: 'İndir (${source.sizeLabel})',
              onPressed: onDownload,
              icon: Icon(Icons.download_rounded, color: accentColor),
            )
          else
            Icon(Icons.check_circle_rounded, color: accentColor, size: 20),
        ],
      ),
    );
  }
}
