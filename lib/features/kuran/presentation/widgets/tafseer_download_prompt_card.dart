import 'package:flutter/material.dart';
import '../../../../core/services/tafseer_service.dart';

/// Card prompting user to download an offline tafseer package on demand.
class TafseerDownloadPromptCard extends StatelessWidget {
  final TafseerSourceInfo source;
  final Color textColor;
  final Color subTextColor;
  final Color accentColor;
  final Color cardBg;
  final bool isDownloading;
  final double downloadProgress;
  final VoidCallback onDownload;

  const TafseerDownloadPromptCard({
    super.key,
    required this.source,
    required this.textColor,
    required this.subTextColor,
    required this.accentColor,
    required this.cardBg,
    required this.isDownloading,
    required this.downloadProgress,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PromptHeaderRow(
            source: source,
            textColor: textColor,
            accentColor: accentColor,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${source.eraBadge} • İndirme Boyutu: ${source.sizeLabel}',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            source.description,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              height: 1.5,
              color: textColor.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Uygulamanın ilk kurulum boyutunu şişirmemek için tefsir veritabanları isteğe bağlı indirilir. Bir kez indirildiğinde tamamen çevrimdışı (internetsiz) çalışır.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: subTextColor,
            ),
          ),
          const SizedBox(height: 18),
          _PromptDownloadFooter(
            source: source,
            accentColor: accentColor,
            isDownloading: isDownloading,
            downloadProgress: downloadProgress,
            onDownload: onDownload,
          ),
        ],
      ),
    );
  }
}

class _PromptHeaderRow extends StatelessWidget {
  final TafseerSourceInfo source;
  final Color textColor;
  final Color accentColor;

  const _PromptHeaderRow({
    required this.source,
    required this.textColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.auto_stories_rounded, color: accentColor, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                source.title,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                source.author,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PromptDownloadFooter extends StatelessWidget {
  final TafseerSourceInfo source;
  final Color accentColor;
  final bool isDownloading;
  final double downloadProgress;
  final VoidCallback onDownload;

  const _PromptDownloadFooter({
    required this.source,
    required this.accentColor,
    required this.isDownloading,
    required this.downloadProgress,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    if (isDownloading) {
      return Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: downloadProgress > 0 ? downloadProgress : null,
              minHeight: 8,
              backgroundColor: accentColor.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'İndiriliyor ve indeksleniyor... %${(downloadProgress * 100).toInt()}',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        onPressed: onDownload,
        icon: const Icon(Icons.download_rounded, size: 20),
        label: Text(
          '${source.shortTitle} Paketini İndir (${source.sizeLabel})',
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
