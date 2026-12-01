import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/settings_provider.dart';
import 'settings_ios_list_kit.dart';
import 'settings_juz_audio_sheet.dart';
import 'settings_word_tracking_card.dart';

/// Kelime takip seçimi + Diyanet kıraat ses indirme ve cüz yönetimi bölümü.
class SettingsQuranAudioCard extends ConsumerWidget {
  const SettingsQuranAudioCard({super.key});

  Future<void> _confirmDeleteAllAudios(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = context.l10n;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          l10n.isTurkish ? 'Tüm Sesleri Sil' : 'Delete All Audio',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          l10n.isTurkish
              ? 'İndirilmiş olan tüm Kur\'an ses dosyaları cihazınızdan silinecektir. Devam etmek istiyor musunuz?'
              : 'All downloaded Quran audio files will be removed from your device storage. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirm == true) {
      ref.read(userSettingsProvider.notifier).deleteAllAudios();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isTurkish
                  ? 'Tüm ses dosyaları başarıyla silindi.'
                  : 'All audio files deleted.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final settings = ref.watch(userSettingsProvider);
    final notifier = ref.read(userSettingsProvider.notifier);

    return Column(
      children: [
        const SettingsWordTrackingCard(),
        const SizedBox(height: 12),
        SettingsGroupedCard(
          padding: const EdgeInsets.all(16),
          children: [
            _QuranAudioStorageBox(settings: settings, colors: colors, l10n: l10n),
            const SizedBox(height: 10),
            _QuranAudioActionButtons(
              settings: settings,
              colors: colors,
              l10n: l10n,
              onCancel: notifier.cancelAudioDownload,
              onDownloadAll: notifier.startAudioDownload,
              onOpenJuzManager: () => showSettingsJuzAudioSheet(context),
              onDeleteAll: () => _confirmDeleteAllAudios(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuranAudioStorageBox extends StatelessWidget {
  final SettingsState settings;
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const _QuranAudioStorageBox({
    required this.settings,
    required this.colors,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final isFull = settings.downloadedAudioCount >= 6236;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.translate('Settings_AudioDownload'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isFull
                    ? (l10n.isTurkish ? 'Tüm Kur\'an İndirildi' : 'All Quran Downloaded')
                    : '${settings.downloadedAudioCount} / ${settings.totalAudioCount} ${l10n.isTurkish ? 'Ayet' : 'Verses'}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              if (settings.audioStorageSizeMb > 0)
                Text(
                  '${settings.audioStorageSizeMb.toStringAsFixed(1)} MB',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.secondaryTextAlt,
                  ),
                ),
            ],
          ),
          if (settings.isAudioDownloading) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: settings.audioDownloadProgress > 0
                    ? settings.audioDownloadProgress
                    : null,
                backgroundColor: colors.borderStroke,
                valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${settings.audioDownloadStatus} (%${(settings.audioDownloadProgress * 100).toInt()})',
              style: TextStyle(
                fontSize: 10.5,
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuranAudioActionButtons extends StatelessWidget {
  final SettingsState settings;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onCancel;
  final VoidCallback onDownloadAll;
  final VoidCallback onOpenJuzManager;
  final VoidCallback onDeleteAll;

  const _QuranAudioActionButtons({
    required this.settings,
    required this.colors,
    required this.l10n,
    required this.onCancel,
    required this.onDownloadAll,
    required this.onOpenJuzManager,
    required this.onDeleteAll,
  });

  @override
  Widget build(BuildContext context) {
    if (settings.isAudioDownloading) {
      return SizedBox(
        width: double.infinity,
        height: 40,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: const BorderSide(color: Colors.redAccent),
          ),
          icon: const Icon(Icons.cancel_outlined, size: 16),
          label: Text(
            l10n.isTurkish ? 'İndirmeyi Durdur / İptal Et' : 'Cancel Download',
          ),
          onPressed: onCancel,
        ),
      );
    }
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: Text(
                  settings.downloadedAudioCount >= 6236
                      ? (l10n.isTurkish ? 'Tekrar Kontrol Et' : 'Verify Audio')
                      : (l10n.isTurkish ? 'Tümünü İndir' : 'Download All'),
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
                onPressed: onDownloadAll,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.menu_book_rounded, size: 16),
                label: Text(
                  l10n.isTurkish ? 'Cüz Yönetimi' : 'Juz Manager',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
                onPressed: onOpenJuzManager,
              ),
            ),
          ],
        ),
        if (settings.downloadedAudioCount > 0)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              icon: const Icon(Icons.delete_outline_rounded, size: 14),
              label: Text(
                l10n.isTurkish ? 'Tüm Ses Dosyalarını Sil' : 'Delete All Audio',
                style: const TextStyle(fontSize: 11),
              ),
              onPressed: onDeleteAll,
            ),
          ),
      ],
    );
  }
}
