import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/offline_audio_pack_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/player_progress.dart';
import '../../../monetization/presentation/widgets/cuhela_plus_sheet.dart';
import '../../../monetization/state/monetization_controller.dart';

class OfflineAudioCard extends ConsumerStatefulWidget {
  const OfflineAudioCard({super.key, required this.progress});

  final PlayerProgress progress;

  @override
  ConsumerState<OfflineAudioCard> createState() => _OfflineAudioCardState();
}

class _OfflineAudioCardState extends ConsumerState<OfflineAudioCard> {
  int _cacheBytes = 0;
  bool _downloading = false;
  bool _cancelled = false;
  int _done = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshSize());
  }

  Future<void> _refreshSize() async {
    final bytes = await ref.read(offlineAudioPackServiceProvider).measureCacheBytes();
    if (mounted) setState(() => _cacheBytes = bytes);
  }

  Future<void> _startDownload({required bool isPlusActive}) async {
    if (_downloading) return;
    final levelRepo = ref.read(levelRepositoryProvider);
    final levels = levelRepo.levelsInPack(widget.progress.selectedPackId);
    final allWords = <String>[
      for (final level in levels)
        for (final w in level.words) w.word,
    ];
    final unique = allWords.toSet().toList(growable: false);
    final targetWords = isPlusActive
        ? unique
        : unique.take(OfflineAudioPackService.freePreviewWordLimit).toList(growable: false);

    if (targetWords.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu eserde indirilecek sesli kelime bulunamadı.')),
      );
      return;
    }

    setState(() {
      _downloading = true;
      _cancelled = false;
      _done = 0;
      _total = targetWords.length;
    });

    final downloaded = await ref.read(offlineAudioPackServiceProvider).downloadWords(
          targetWords,
          isCancelled: () => _cancelled || !mounted,
          onProgress: (done, total) {
            if (!mounted) return;
            setState(() {
              _done = done;
              _total = total;
            });
          },
        );
    await _refreshSize();
    if (!mounted) return;
    setState(() => _downloading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _cancelled
              ? 'Ses indirme durduruldu ($downloaded kelime kaydedildi).'
              : '$downloaded kelime çevrimdışı önbelleğe alındı.',
        ),
      ),
    );
  }

  Future<void> _clearCache() async {
    if (_downloading) return;
    await ref.read(offlineAudioPackServiceProvider).clearCache();
    await _refreshSize();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ses önbelleği temizlendi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isPlus = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final pack = ref
        .watch(levelRepositoryProvider)
        .packById(widget.progress.selectedPackId);
    final packTitle = pack?.title ?? 'Aktif Eser';
    final mbText = (_cacheBytes / (1024 * 1024)).toStringAsFixed(1);

    return GameTactileCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      elevationDepth: 2,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.download_for_offline_outlined, color: palette.accent),
            title: Text('$packTitle • Çevrimdışı Ses Paketi'),
            subtitle: Text(
              _downloading
                  ? 'İndiriliyor: $_done / $_total kelime'
                  : (isPlus
                      ? 'Tüm eseri Wi-Fi üzerinden cihaza indir'
                      : 'Ücretsiz önizleme: ${OfflineAudioPackService.freePreviewWordLimit} kelime (Plus: Tümü)'),
            ),
            trailing: _downloading
                ? TextButton(
                    onPressed: () => setState(() => _cancelled = true),
                    child: const Text('Durdur'),
                  )
                : FilledButton.tonal(
                    onPressed: () => _startDownload(isPlusActive: isPlus),
                    child: const Text('İndir'),
                  ),
          ),
          if (_downloading && _total > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: LinearProgressIndicator(value: _done / _total),
            ),
          if (!isPlus && !_downloading) ...[
            Divider(color: palette.border),
            ListTile(
              dense: true,
              leading: Icon(Icons.workspace_premium_outlined, color: palette.coral),
              title: const Text('Tam Çevrimdışı Ses İçin Cühela Plus'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showCuhelaPlusSheet(context),
            ),
          ],
          Divider(color: palette.border),
          ListTile(
            leading: Icon(Icons.cleaning_services_outlined, color: palette.inkMuted),
            title: const Text('Ses Önbelleği'),
            subtitle: Text('$mbText MB / 40.0 MB kullanılıyor'),
            trailing: TextButton(
              onPressed: _downloading || _cacheBytes == 0 ? null : _clearCache,
              child: const Text('Temizle'),
            ),
          ),
        ],
      ),
    );
  }
}
