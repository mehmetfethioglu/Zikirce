import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/providers/tv_mode_provider.dart';
import '../../../core/services/audio_sync_service.dart';
import '../../../core/services/ios_now_playing_service.dart';
import '../../../core/services/quran_page_repository.dart';
import '../../kuran/providers/kuran_providers.dart';
import '../../settings/providers/settings_provider.dart';
import '../data/mukabele_audio_source_repository.dart';
import '../domain/mukabele_playback_models.dart';
import 'mukabele_progress_service.dart';
import 'mukabele_word_sync_clock.dart';

/// Mukabele ses kuyruğu oynatıcısı, parça geçişleri ve kelime-senkron olay işleyicisi.
class MukabeleQueueRunner {
  final WidgetRef ref;
  final AudioPlayer player;
  final MukabeleWordSyncClock clock;
  final MukabeleAudioSourceRepository repo;
  final MukabelePlaybackSnapshot Function() getState;
  final void Function(MukabelePlaybackSnapshot next) emitState;
  final bool Function() isDisposed;
  final int Function() getEffectiveTvOffsetMs;
  final bool Function() isMushafView;
  final bool Function() isMealOnlyView;
  final VoidCallback onScrollToActiveWord;
  final void Function({required bool preferActiveWord}) onScrollToActiveVerse;
  final Future<void> Function() onPageCompleted;
  final List<String> Function(String ayetText) parsePureWords;

  List<MukabeleQueueItemMeta> playlistItems = [];
  int lastHandledQueueIndex = -1;
  int queueGeneration = 0;
  bool isAdvancingWindowsItem = false;

  void cancelPending() {
    queueGeneration++;
    isAdvancingWindowsItem = false;
  }

  MukabeleQueueRunner({
    required this.ref,
    required this.player,
    required this.clock,
    required this.repo,
    required this.getState,
    required this.emitState,
    required this.isDisposed,
    required this.getEffectiveTvOffsetMs,
    required this.isMushafView,
    required this.isMealOnlyView,
    required this.onScrollToActiveWord,
    required this.onScrollToActiveVerse,
    required this.onPageCompleted,
    required this.parsePureWords,
  });

  void handlePlayerStateChanged(PlayerState pState) {
    if (isDisposed()) return;
    final state = getState();
    final isPlaying = pState.playing;
    final isBuffering = pState.processingState == ProcessingState.loading ||
        pState.processingState == ProcessingState.buffering;
    clock.syncStopwatchWithPlayer(
      isPlaying: isPlaying,
      processingState: pState.processingState,
    );

    if (state.isPlaying != isPlaying || state.isBuffering != isBuffering) {
      final updated = state.copyWith(isPlaying: isPlaying, isBuffering: isBuffering);
      emitState(updated);
      MukabeleProgressService.syncNowPlaying(state: updated, player: player);
      if (updated.isPlayingBesmele) {
        MukabeleProgressService.syncExternalAudio(
          ref: ref,
          state: updated,
          player: player,
          isPlaying: isPlaying && !isBuffering,
          isLoading: isBuffering,
          surahIdOverride: 1,
          ayahIdOverride: 1,
          wordOrderOverride: 0,
        );
      } else {
        MukabeleProgressService.syncExternalAudio(
          ref: ref,
          state: updated,
          player: player,
          isPlaying: isPlaying && !isBuffering && clock.hasAudioClockStarted,
          isLoading: isBuffering,
        );
      }
    }

    if (pState.processingState == ProcessingState.completed &&
        !isAdvancingWindowsItem) {
      isAdvancingWindowsItem = true;
      if (lastHandledQueueIndex >= 0 &&
          lastHandledQueueIndex + 1 < playlistItems.length) {
        unawaited(playQueueItem(lastHandledQueueIndex + 1));
      } else {
        isAdvancingWindowsItem = false;
        unawaited(onPageCompleted());
      }
    }
  }

  void tickWordSync() {
    final state = getState();
    if (isDisposed() || isAdvancingWindowsItem || state.isPlayingBesmele) return;
    if (!state.isPlaying && !player.playing) return;
    final verse = state.currentVerse;
    if (verse == null) return;

    final tick = clock.evaluateTick(
      player: player,
      verse: verse,
      currentActiveWord: state.activeWordOrder,
      playbackSpeed: state.playbackSpeed,
      isTvMode: ref.read(isTvModeProvider),
      offsetMs: getEffectiveTvOffsetMs(),
      parsePureWords: parsePureWords,
    );
    if (tick == null || isDisposed()) return;

    final updated = state.copyWith(
      activeWordOrder: tick.activeWord,
      activeWordDurationMs: tick.wordDurationMs,
      hasAudioClockStartedForVerse: clock.hasAudioClockStarted,
    );
    emitState(updated);
    if (!isMushafView() && !isMealOnlyView()) onScrollToActiveWord();

    final trackDurMs = player.duration?.inMilliseconds ?? 1;
    MukabeleProgressService.syncExternalAudio(
      ref: ref,
      state: updated,
      player: player,
      isPlaying: (updated.isPlaying || player.playing) && clock.hasAudioClockStarted,
      isLoading: updated.isBuffering,
      wordOrderOverride: tick.activeWord,
      wordDurationOverride: tick.wordDurationMs,
      progressOverride:
          trackDurMs > 0 ? (tick.effectiveMs / trackDurMs).clamp(0.0, 1.0) : 0.0,
    );
  }

  Future<void> buildAndPlayPageQueue(
    int startVerseIndex, {
    required bool includeInitialBesmele,
    int seekMs = 0,
    bool useFallbackCdn = false,
  }) async {
    if (isDisposed()) return;
    final state = getState();
    final verses = state.pageVerses;
    if (verses.isEmpty || startVerseIndex < 0 || startVerseIndex >= verses.length) {
      return;
    }

    final isBesmeleEnabled =
        ref.read(settingsProvider).isPlayBesmeleOnStartEnabled;
    final myQueueGen = ++queueGeneration;
    emitState(state.copyWith(isBuffering: true, activeWordOrder: 0));
    try {
      if (ref.read(kuranAudioNotifierProvider).isPlaying) {
        await ref.read(kuranAudioNotifierProvider.notifier).stop();
      }
    } catch (e) {
      debugPrint('[MukabeleQueueRunner] stop active audio warning: $e');
    }
    if (isDisposed() || myQueueGen != queueGeneration) return;

    await AudioSyncService.configureAudioSession();
    await IosNowPlayingService.beginTransitionTask();
    if (isDisposed() || myQueueGen != queueGeneration) return;

    final planned = MukabeleQueuePlanner.buildPageQueue(
      verses,
      startVerseIndex: startVerseIndex,
      includeInitialBesmele: includeInitialBesmele,
      seekMs: seekMs,
      isBesmeleSettingEnabled: isBesmeleEnabled,
    );
    if (planned.needsBesmeleDownload) repo.prefetchBesmele();
    if (isDisposed() || myQueueGen != queueGeneration) return;

    playlistItems = planned.items;
    repo.prefetchUpcomingVerses(verses, startVerseIndex, state.currentPage);
    await playQueueItem(
      planned.initialQueueIndex,
      seekMs: seekMs,
      useFallbackCdn: useFallbackCdn,
    );
  }

  Future<void> playQueueItem(
    int qIdx, {
    int seekMs = 0,
    bool useFallbackCdn = false,
  }) async {
    if (isDisposed()) {
      isAdvancingWindowsItem = false;
      return;
    }
    final state = getState();
    if (qIdx < 0 || qIdx >= playlistItems.length || state.pageVerses.isEmpty) {
      isAdvancingWindowsItem = false;
      return;
    }

    final myGen = ++queueGeneration;
    isAdvancingWindowsItem = true;
    final meta = playlistItems[qIdx];
    final prevVerseIndex = state.currentVerseIndex;
    final wasPlayingBesmele = state.isPlayingBesmele;
    lastHandledQueueIndex = qIdx;

    clock.reset(
      seekMs: seekMs,
      isPlaying: false,
      isBuffering: state.isBuffering,
      processingState: player.processingState,
    );
    final updated = state.copyWith(
      isPlayingBesmele: meta.isBesmele,
      currentVerseIndex: meta.verseIndex,
      activeWordOrder: meta.isBesmele ? 0 : 1,
      hasAudioClockStartedForVerse: clock.hasAudioClockStarted,
    );
    emitState(updated);

    final verse = updated.pageVerses[meta.verseIndex];
    MukabeleProgressService.syncExternalAudio(
      ref: ref,
      state: updated,
      player: player,
      isPlaying: false,
      isLoading: true,
      surahIdOverride: verse.sureId,
      ayahIdOverride: verse.ayetId,
      wordOrderOverride: meta.isBesmele ? 0 : 1,
      progressOverride: 0.0,
    );

    try {
      final source = await repo.resolveAyahAudioSource(
        surahId: meta.isBesmele ? 1 : verse.sureId,
        ayahId: meta.isBesmele ? 1 : verse.ayetId,
        pageId: meta.isBesmele ? 1 : updated.currentPage,
        useFallbackCdn: useFallbackCdn,
      );
      if (isDisposed() || myGen != queueGeneration) return;
      if (player.playing) await player.pause();
      await player.setLoopMode(LoopMode.off);
      if (isDisposed() || myGen != queueGeneration) return;
      await player.setAudioSource(
        source,
        initialPosition:
            seekMs > 0 ? Duration(milliseconds: seekMs) : Duration.zero,
      );
      if (isDisposed() || myGen != queueGeneration) return;

      await player.setSpeed(updated.playbackSpeed);
      if (isDisposed() || myGen != queueGeneration) return;
      clock.reset(
        seekMs: seekMs,
        isPlaying: false,
        isBuffering: updated.isBuffering,
        processingState: player.processingState,
      );
      isAdvancingWindowsItem = false;
      unawaited(player.play());
      _applyPostLoadSync(
        verse,
        isBesmele: meta.isBesmele,
        seekMs: seekMs,
        scrollVerse: !meta.isBesmele && !isMushafView(),
        shouldPrefetch: !meta.isBesmele &&
            (wasPlayingBesmele || prevVerseIndex != meta.verseIndex),
      );
    } catch (e) {
      isAdvancingWindowsItem = false;
      debugPrint('[MukabeleQueueRunner] Single item playback error: $e');
      if (!isDisposed() && !useFallbackCdn && myGen == queueGeneration) {
        await playQueueItem(qIdx, seekMs: seekMs, useFallbackCdn: true);
      }
    }
  }

  void _applyPostLoadSync(
    QuranAyatModel verse, {
    required bool isBesmele,
    required int seekMs,
    required bool scrollVerse,
    required bool shouldPrefetch,
  }) {
    if (isDisposed()) return;
    final state = getState();
    if (isBesmele) {
      MukabeleProgressService.syncExternalAudio(
        ref: ref,
        state: state,
        player: player,
        isPlaying: false,
        isLoading: false,
        surahIdOverride: verse.sureId,
        ayahIdOverride: verse.ayetId,
        wordOrderOverride: 0,
        progressOverride: 0.0,
      );
    } else {
      final pureWords = parsePureWords(verse.ayetText);
      final initialWord = seekMs > 0
          ? AudioSyncService.getActiveWordOrder(
              verse.sureId,
              verse.ayetId,
              seekMs.toDouble(),
              renderedWordCount: pureWords.length,
              ayahWords: pureWords,
            )
          : 1;
      final firstWordDur = AudioSyncService.getWordDurationMs(
        verse.sureId,
        verse.ayetId,
        initialWord,
        ayahWords: pureWords,
        trackDurationMs: player.duration?.inMilliseconds,
      );
      final updated = state.copyWith(
        activeWordOrder: initialWord,
        activeWordDurationMs: firstWordDur,
      );
      emitState(updated);
      MukabeleProgressService.syncExternalAudio(
        ref: ref,
        state: updated,
        player: player,
        isPlaying: false,
        isLoading: false,
        surahIdOverride: verse.sureId,
        ayahIdOverride: verse.ayetId,
        wordOrderOverride: initialWord,
        wordDurationOverride: firstWordDur,
        progressOverride: 0.0,
      );
    }

    if (scrollVerse) onScrollToActiveVerse(preferActiveWord: seekMs > 0);
    if (shouldPrefetch) {
      repo.prefetchUpcomingVerses(
        state.pageVerses,
        state.currentVerseIndex,
        state.currentPage,
      );
    }
    MukabeleProgressService.syncNowPlaying(state: getState(), player: player);
  }
}
