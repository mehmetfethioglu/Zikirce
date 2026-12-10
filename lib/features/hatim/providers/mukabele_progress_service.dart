import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/services/cloud_sync_engine.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/services/ios_now_playing_service.dart';
import '../../kuran/providers/kuran_providers.dart';
import '../domain/mukabele_playback_models.dart';
import 'hatim_providers.dart';

/// Mukabele hatim ilerleme kaydı, iOS Now Playing ve KuranAudioNotifier senkronizasyon servisi.
class MukabeleProgressService {
  const MukabeleProgressService._();

  static void syncNowPlaying({
    required MukabelePlaybackSnapshot state,
    required AudioPlayer player,
  }) {
    final verse = state.currentVerse;
    if (verse == null) return;
    final surahName = verse.sure?.sureNameTurkish ?? '${verse.sureId}. Sûre';
    final title = state.isPlayingBesmele
        ? 'Besmele-i Şerif ($surahName)'
        : '$surahName · ${verse.ayetId}. Âyet';
    IosNowPlayingService.updateNowPlaying(
      title: title,
      subtitle: 'Zikirce Mukabele • Cüz ${state.juzNo} • Sayfa ${state.currentPage}',
      isPlaying: state.isPlaying,
      durationMs: player.duration?.inMilliseconds ?? 0,
      positionMs: player.position.inMilliseconds,
      speed: state.playbackSpeed,
    );
  }

  static void syncExternalAudio({
    required WidgetRef ref,
    required MukabelePlaybackSnapshot state,
    required AudioPlayer player,
    required bool isPlaying,
    required bool isLoading,
    int? surahIdOverride,
    int? ayahIdOverride,
    int? wordOrderOverride,
    int? wordDurationOverride,
    double? playbackSpeedOverride,
    double? progressOverride,
    bool Function()? isDisposed,
  }) {
    if (isDisposed?.call() == true) return;
    final verse = state.currentVerse;
    final surahId = surahIdOverride ?? verse?.sureId;
    final ayahId = ayahIdOverride ?? verse?.ayetId;
    if (surahId == null || ayahId == null) return;

    final durMs = player.duration?.inMilliseconds ?? 1;
    final computedProgress = progressOverride ??
        (durMs > 0
            ? (player.position.inMilliseconds / durMs).clamp(0.0, 1.0)
            : 0.0);

    ref.read(kuranAudioNotifierProvider.notifier).syncExternalState(
          KuranAudioState(
            isPlaying: isPlaying,
            isLoading: isLoading,
            currentSurahId: surahId,
            currentAyahId: ayahId,
            currentWordOrder: wordOrderOverride ?? state.activeWordOrder,
            activeWordDurationMs:
                wordDurationOverride ?? state.activeWordDurationMs,
            playbackSpeed: playbackSpeedOverride ?? state.playbackSpeed,
            playbackProgress: computedProgress,
          ),
        );
  }

  static Future<void> recordCompletedPage({
    required WidgetRef ref,
    required int completedPage,
    required String? activeHatimId,
    bool Function()? isDisposed,
  }) async {
    if (isDisposed?.call() == true) return;
    try {
      final targetId =
          activeHatimId ?? ref.read(activeMukabeleHatimProvider).valueOrNull?.id;
      if (targetId != null) {
        final hatimNotifier = ref.read(hatimNotifierProvider);
        await hatimNotifier.updateHatimPageProgress(
          hatimId: targetId,
          targetPage: completedPage,
        );
        await hatimNotifier.saveMukabeleLastPage(
          targetId,
          (completedPage + 1).clamp(1, 605),
        );
      }
    } catch (e) {
      debugPrint('[MukabeleProgressService] recordCompletedPage error: $e');
    }

    CloudSyncEngine.instance.triggerDebouncedSync(
      (isDisposed?.call() == true) ? null : ref,
    );
    HapticService.selectionClick();
  }
}
