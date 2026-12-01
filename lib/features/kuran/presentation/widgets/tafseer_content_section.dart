import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/services/tafseer_service.dart';
import 'tafseer_download_prompt_card.dart';
import 'tafseer_loaded_content_view.dart';

/// Tafseer tab body: source chips, library manager trigger, and rendered text.
class TafseerContentSection extends StatelessWidget {
  final TafseerSourceInfo activeSourceInfo;
  final Set<String> downloadedTafseerIds;
  final bool isLoading;
  final bool isCurrentSourceDownloaded;
  final bool isDownloading;
  final double downloadProgress;
  final TafseerEntryResult? tafseerEntry;
  final Color textColor;
  final Color subTextColor;
  final Color accentColor;
  final Color cardBg;
  final double fontSize;
  final VoidCallback onOpenLibraryManager;
  final ValueChanged<String> onSelectSource;
  final VoidCallback onDownloadActiveSource;

  const TafseerContentSection({
    super.key,
    required this.activeSourceInfo,
    required this.downloadedTafseerIds,
    required this.isLoading,
    required this.isCurrentSourceDownloaded,
    required this.isDownloading,
    required this.downloadProgress,
    required this.tafseerEntry,
    required this.textColor,
    required this.subTextColor,
    required this.accentColor,
    required this.cardBg,
    required this.fontSize,
    required this.onOpenLibraryManager,
    required this.onSelectSource,
    required this.onDownloadActiveSource,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'TEFSİR KAYNAĞI SEÇİN',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: subTextColor,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              onPressed: onOpenLibraryManager,
              icon: Icon(Icons.cloud_download_outlined, size: 16, color: accentColor),
              label: Text(
                'Kütüphaneyi Yönet',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _TafseerSourceSelectorStrip(
          activeSourceId: activeSourceInfo.id,
          downloadedTafseerIds: downloadedTafseerIds,
          accentColor: accentColor,
          cardBg: cardBg,
          textColor: textColor,
          subTextColor: subTextColor,
          onSelectSource: onSelectSource,
        ),
        const SizedBox(height: 16),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (!isCurrentSourceDownloaded)
          TafseerDownloadPromptCard(
            source: activeSourceInfo,
            textColor: textColor,
            subTextColor: subTextColor,
            accentColor: accentColor,
            cardBg: cardBg,
            isDownloading: isDownloading,
            downloadProgress: downloadProgress,
            onDownload: onDownloadActiveSource,
          )
        else if (tafseerEntry == null || tafseerEntry!.tefsirText.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Bu âyet-i kerîme önceki veya sonraki âyet grubuyla birlikte tefsir edilmiştir.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: fontSize,
                color: subTextColor,
              ),
            ),
          )
        else
          TafseerLoadedContentView(
            entry: tafseerEntry!,
            textColor: textColor,
            subTextColor: subTextColor,
            accentColor: accentColor,
            cardBg: cardBg,
            fontSize: fontSize,
          ),
      ],
    );
  }
}

class _TafseerSourceSelectorStrip extends StatelessWidget {
  final String activeSourceId;
  final Set<String> downloadedTafseerIds;
  final Color accentColor;
  final Color cardBg;
  final Color textColor;
  final Color subTextColor;
  final ValueChanged<String> onSelectSource;

  const _TafseerSourceSelectorStrip({
    required this.activeSourceId,
    required this.downloadedTafseerIds,
    required this.accentColor,
    required this.cardBg,
    required this.textColor,
    required this.subTextColor,
    required this.onSelectSource,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: TafseerService.availableSources.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final src = TafseerService.availableSources[index];
          final isSelected = src.id == activeSourceId;
          final isDownloaded = downloadedTafseerIds.contains(src.id);

          return ChoiceChip(
            selected: isSelected,
            showCheckmark: false,
            selectedColor: accentColor,
            backgroundColor: cardBg,
            side: BorderSide(
              color: isSelected
                  ? accentColor
                  : subTextColor.withValues(alpha: 0.22),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDownloaded
                      ? Icons.check_circle_rounded
                      : Icons.download_for_offline_outlined,
                  size: 15,
                  color: isSelected
                      ? Colors.white
                      : (isDownloaded ? accentColor : subTextColor),
                ),
                const SizedBox(width: 6),
                Text(
                  src.shortTitle,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : textColor,
                  ),
                ),
                if (!isDownloaded) ...[
                  const SizedBox(width: 5),
                  Text(
                    '(${src.sizeLabel})',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.85)
                          : subTextColor,
                    ),
                  ),
                ],
              ],
            ),
            onSelected: (_) {
              HapticFeedback.selectionClick();
              onSelectSource(src.id);
            },
          );
        },
      ),
    );
  }
}
