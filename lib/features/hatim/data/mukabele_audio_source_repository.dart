import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/audio_download_service.dart';
import '../../../core/services/quran_page_repository.dart';
import '../domain/mukabele_tv_sync_helper.dart';

/// Mukabele için sayfa verisi, yerel/CDN ses kaynakları ve TV senkron tercih I/O katmanı.
class MukabeleAudioSourceRepository {
  const MukabeleAudioSourceRepository();

  Future<int?> loadSavedTvSyncOffsetMs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedOffset = prefs.getInt(MukabeleTvSyncHelper.prefKey);
      if (savedOffset == null) return null;
      return savedOffset.clamp(
        MukabeleTvSyncHelper.minOffsetMs,
        MukabeleTvSyncHelper.maxOffsetMs,
      );
    } catch (e) {
      debugPrint('[MukabeleAudioSourceRepo] TV sync pref load warning: $e');
      return null;
    }
  }

  Future<int?> saveTvSyncOffsetMs(int? value) async {
    final clamped = value?.clamp(
      MukabeleTvSyncHelper.minOffsetMs,
      MukabeleTvSyncHelper.maxOffsetMs,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      if (clamped == null) {
        await prefs.remove(MukabeleTvSyncHelper.prefKey);
      } else {
        await prefs.setInt(MukabeleTvSyncHelper.prefKey, clamped);
      }
    } catch (e) {
      debugPrint('[MukabeleAudioSourceRepo] TV sync pref save warning: $e');
    }
    return clamped;
  }

  Future<({List<QuranAyatModel> verses, Map<String, String> meals})>
      loadPageData(int page) async {
    final pageData = await QuranPageRepository.getPage(page);
    final meals = <String, String>{};
    for (final m in pageData.mealAyats) {
      meals['${m.sureId}_${m.ayetId}'] = m.ayetText;
    }
    return (verses: pageData.quranAyats, meals: meals);
  }

  Future<AudioSource> resolveAyahAudioSource({
    required int surahId,
    required int ayahId,
    required int pageId,
    required bool useFallbackCdn,
  }) async {
    final soundsDir = await AudioDownloadService.getSoundsDirectory();
    await AudioDownloadService.ensureVerseDownloaded(
      surahId,
      ayahId,
      pageId: pageId,
    ).timeout(const Duration(milliseconds: 1800), onTimeout: () => null);

    final localPath =
        '${soundsDir.path}${Platform.pathSeparator}audio_${surahId}_$ayahId.mp3';
    final localFile = File(localPath);
    if (!useFallbackCdn &&
        AudioDownloadService.isValidDiyanetAudioFile(localFile)) {
      return AudioSource.file(localPath);
    }

    final url = AudioDownloadService.getDiyanetAudioUrl(
      surahId,
      ayahId,
      pageId: pageId,
    );
    return AudioSource.uri(Uri.parse(url));
  }

  void prefetchUpcomingVerses(
    List<QuranAyatModel> verses,
    int fromVerseIndex,
    int currentPage,
  ) {
    for (int offset = 0; offset <= 4; offset++) {
      final idx = fromVerseIndex + offset;
      if (idx >= 0 && idx < verses.length) {
        final v = verses[idx];
        unawaited(AudioDownloadService.ensureVerseDownloaded(
          v.sureId,
          v.ayetId,
          pageId: currentPage,
        ));
      }
    }
  }

  void prefetchBesmele() {
    unawaited(AudioDownloadService.ensureVerseDownloaded(1, 1, pageId: 1));
  }
}
