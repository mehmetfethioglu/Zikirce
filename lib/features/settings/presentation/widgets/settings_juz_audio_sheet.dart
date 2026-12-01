import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/audio_download_service.dart';
import '../../../../core/services/audio_sync_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/settings_provider.dart';

/// Cüz bazlı ses yönetimi alt çekmecesini açar.
void showSettingsJuzAudioSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const SettingsJuzAudioSheet(),
  );
}

class SettingsJuzAudioSheet extends ConsumerStatefulWidget {
  const SettingsJuzAudioSheet({super.key});

  @override
  ConsumerState<SettingsJuzAudioSheet> createState() =>
      _SettingsJuzAudioSheetState();
}

class _SettingsJuzAudioSheetState
    extends ConsumerState<SettingsJuzAudioSheet> {
  final Map<int, ({int downloaded, int total})> _juzStatusMap = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() => _isLoading = true);
    for (int j = 1; j <= 30; j++) {
      _juzStatusMap[j] = await AudioDownloadService.getJuzDownloadStatus(j);
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _refreshSingleJuz(int j) async {
    final status = await AudioDownloadService.getJuzDownloadStatus(j);
    if (mounted) setState(() => _juzStatusMap[j] = status);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDownloading =
        ref.watch(userSettingsProvider.select((s) => s.isAudioDownloading));
    final downloadStatus =
        ref.watch(userSettingsProvider.select((s) => s.audioDownloadStatus));

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(50),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            _JuzSheetHeader(colors: colors, l10n: l10n),
            const Divider(height: 1),
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: colors.accent))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: 30,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final juz = index + 1;
                        return _JuzAudioRowTile(
                          juz: juz,
                          status: _juzStatusMap[juz] ?? (downloaded: 0, total: 0),
                          isAudioDownloading: isDownloading,
                          isCurrentDownloading: isDownloading &&
                              downloadStatus.contains('$juz. Cüz'),
                          colors: colors,
                          l10n: l10n,
                          onDelete: () async {
                            await ref.read(userSettingsProvider.notifier).deleteJuzAudios(juz);
                            await _refreshSingleJuz(juz);
                          },
                          onDownload: () async {
                            await ref.read(userSettingsProvider.notifier).downloadJuz(juz);
                            await _refreshSingleJuz(juz);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JuzSheetHeader extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const _JuzSheetHeader({required this.colors, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 10, bottom: 8),
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: colors.borderStroke,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.isTurkish ? 'Cüz Bazlı Ses Yönetimi' : 'Juz Audio Manager',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.isTurkish
                          ? 'Dilediğiniz cüzü tek tek indirin veya yer açmak için silin.'
                          : 'Download or remove audio files per Juz.',
                      style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                color: colors.secondaryTextAlt,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JuzAudioRowTile extends StatelessWidget {
  final int juz;
  final ({int downloaded, int total}) status;
  final bool isAudioDownloading;
  final bool isCurrentDownloading;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onDelete;
  final VoidCallback onDownload;

  const _JuzAudioRowTile({
    required this.juz,
    required this.status,
    required this.isAudioDownloading,
    required this.isCurrentDownloading,
    required this.colors,
    required this.l10n,
    required this.onDelete,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final (startPage, endPage) = AudioSyncService.getJuzPageRange(juz);
    final isComplete = status.total > 0 && status.downloaded >= status.total;
    final hasSome = status.downloaded > 0;
    final statusText = isComplete
        ? (l10n.isTurkish
            ? '✅ Tamamı İndirildi (${status.total} Ayet)'
            : '✅ Downloaded (${status.total} Verses)')
        : (hasSome
            ? '${status.downloaded} / ${status.total} ${l10n.isTurkish ? 'Ayet İndirildi' : 'Verses'}'
            : (l10n.isTurkish ? 'İndirilmedi (${status.total} Ayet)' : 'Not downloaded'));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isComplete ? Colors.green.withAlpha(90) : colors.borderStroke,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isComplete
                  ? Colors.green.withAlpha(35)
                  : colors.accent.withAlpha(25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '$juz',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isComplete ? Colors.green : colors.accent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$juz. Cüz  (Sayfa $startPage - $endPage)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11,
                    color: isComplete ? Colors.green : colors.secondaryTextAlt,
                    fontWeight: isComplete ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          if (isCurrentDownloading)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          else ...[
            if (hasSome)
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                color: Colors.redAccent,
                tooltip: l10n.isTurkish ? 'Cüzü Sil' : 'Delete Juz',
                onPressed: isAudioDownloading ? null : onDelete,
              ),
            IconButton(
              icon: Icon(
                isComplete
                    ? Icons.check_circle_rounded
                    : (hasSome ? Icons.downloading_rounded : Icons.download_rounded),
                size: 22,
              ),
              color: isComplete ? Colors.green : colors.accent,
              onPressed: isAudioDownloading ? null : onDownload,
            ),
          ],
        ],
      ),
    );
  }
}
