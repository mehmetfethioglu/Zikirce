import 'package:flutter/material.dart';

import '../../domain/hifz_local_model_catalog.dart';

/// Card widget displaying a single downloadable offline Quran AI model pack.
class HifzLocalModelPackCard extends StatelessWidget {
  final HifzLocalModelPack pack;
  final bool isInstalled;
  final bool isActive;
  final bool isDownloadingThis;
  final bool anyDownloading;
  final double downloadProgress;
  final String? downloadStatus;
  final Color cardBg;
  final Color border;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onUse;
  final VoidCallback onDelete;

  const HifzLocalModelPackCard({
    super.key,
    required this.pack,
    required this.isInstalled,
    required this.isActive,
    required this.isDownloadingThis,
    required this.anyDownloading,
    required this.downloadProgress,
    required this.downloadStatus,
    required this.cardBg,
    required this.border,
    required this.primaryText,
    required this.secondaryText,
    required this.onDownload,
    required this.onCancel,
    required this.onUse,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? const Color(0xFF059669) : border,
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  pack.title,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: primaryText),
                ),
              ),
              Text(
                pack.formattedSize,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: secondaryText),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(pack.subtitle, style: TextStyle(fontSize: 12, color: secondaryText)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _PackBadge(label: pack.capabilityBadge, color: const Color(0xFF0D9488)),
              _PackBadge(label: pack.licenseLabel, color: const Color(0xFF6366F1)),
              if (pack.isRecommended)
                const _PackBadge(label: 'Önerilen', color: Color(0xFFD97706)),
              if (isActive) const _PackBadge(label: 'Etkin', color: Color(0xFF059669)),
            ],
          ),
          if (isDownloadingThis) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(value: downloadProgress, color: const Color(0xFF059669)),
            const SizedBox(height: 4),
            Text(
              downloadStatus ?? 'İndiriliyor...',
              style: TextStyle(fontSize: 11, color: secondaryText),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (isDownloadingThis)
                OutlinedButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('İptal'),
                )
              else if (!isInstalled)
                ElevatedButton.icon(
                  key: Key('download_pack_${pack.id.name}'),
                  onPressed: anyDownloading ? null : onDownload,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('İndir'),
                )
              else ...[
                ElevatedButton.icon(
                  key: Key('use_pack_${pack.id.name}'),
                  onPressed: isActive ? null : onUse,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                  label: Text(isActive ? 'Kullanımda' : 'Kullan'),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Paketi Sil',
                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
                  onPressed: onDelete,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PackBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _PackBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
