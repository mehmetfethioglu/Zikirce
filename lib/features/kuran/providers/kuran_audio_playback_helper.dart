import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/audio_download_service.dart';
import '../../../../core/services/ios_now_playing_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import 'kuran_audio_state.dart';

typedef QueueVerseItem = ({
  int surahId,
  int ayahId,
  int pageId,
  List<String> words,
});

/// Pure queue preparation, CDN fallback resolution, and NowPlaying metadata helper.
class KuranAudioPlaybackHelper {
  KuranAudioPlaybackHelper._();

  static void syncNowPlaying(KuranAudioState state, Duration? duration, Duration position) {
    if (!state.isBarVisible) return;
    final surah = SurahDataProvider.surahs
        .where((s) => s.id == state.currentSurahId)
        .firstOrNull;
    final surahName = surah?.name ?? '${state.currentSurahId}. Sûre';
    IosNowPlayingService.updateNowPlaying(
      title: '$surahName Sûresi · ${state.currentAyahId}. Âyet',
      subtitle: "Zikirce • Kur'an-ı Kerim Mushaf Tilaveti",
      isPlaying: state.isPlaying,
      durationMs: duration?.inMilliseconds ?? 0,
      positionMs: position.inMilliseconds,
    );
  }

  static Future<AudioSource> resolveAudioSource(QueueVerseItem item) async {
    final soundsDirPath = (await AudioDownloadService.getSoundsDirectory()).path;
    await AudioDownloadService.ensureVerseDownloaded(
      item.surahId,
      item.ayahId,
      pageId: item.pageId,
    ).timeout(const Duration(milliseconds: 1800), onTimeout: () => null);

    final localPath =
        '$soundsDirPath${Platform.pathSeparator}audio_${item.surahId}_${item.ayahId}.mp3';
    if (AudioDownloadService.isValidDiyanetAudioFile(File(localPath))) {
      return AudioSource.file(localPath);
    }
    final url = AudioDownloadService.getDiyanetAudioUrl(
      item.surahId,
      item.ayahId,
      pageId: item.pageId,
    );
    return AudioSource.uri(Uri.parse(url));
  }

  static void prefetchUpcoming(List<QueueVerseItem> queue, int currentIdx) {
    for (int offset = 1; offset <= 3; offset++) {
      final nextIdx = currentIdx + offset;
      if (nextIdx < queue.length) {
        final next = queue[nextIdx];
        unawaited(
          AudioDownloadService.ensureVerseDownloaded(
            next.surahId,
            next.ayahId,
            pageId: next.pageId,
          ),
        );
      }
    }
  }

  /// Sayfanın son âyeti çalarken bir sonraki sayfanın ilk âyetini önceden indirir.
  static void prefetchNextPageFirstVerse(int currentPageId) {
    if (currentPageId >= 605) return;
    final nextPageId = currentPageId + 1;
    unawaited(() async {
      try {
        final pageData = await QuranPageRepository.getPage(nextPageId);
        if (pageData.quranAyats.isEmpty) return;
        final first = pageData.quranAyats.first;
        await AudioDownloadService.ensureVerseDownloaded(
          first.sureId,
          first.ayetId,
          pageId: nextPageId,
        );
      } catch (e) {
        debugPrint('[KuranAudioPlaybackHelper] prefetchNextPageFirstVerse: $e');
      }
    }());
  }

  static Future<(List<QueueVerseItem>, int)> buildPageQueue({
    required int surahId,
    required int ayahId,
    int? pageId,
  }) async {
    final queueItems = <QueueVerseItem>[];
    int initialIdx = 0;
    if (pageId != null) {
      final pageData = await QuranPageRepository.getPage(pageId);
      for (int i = 0; i < pageData.quranAyats.length; i++) {
        final a = pageData.quranAyats[i];
        queueItems.add((
          surahId: a.sureId,
          ayahId: a.ayetId,
          pageId: pageId,
          words: QuranWordHighlighter.extractPureWords(a.ayetText),
        ));
        if (a.sureId == surahId && a.ayetId == ayahId) initialIdx = i;
      }
    }
    if (queueItems.isEmpty) {
      queueItems.add((
        surahId: surahId,
        ayahId: ayahId,
        pageId: pageId ?? 1,
        words: const <String>[],
      ));
    }
    return (queueItems, initialIdx);
  }
}
