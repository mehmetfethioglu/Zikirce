import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/constants/surah_data_provider.dart';
import '../../../core/services/audio_download_service.dart';
import '../../../core/services/audio_sync_service.dart';
import '../../../core/services/quran_page_repository.dart';
import '../domain/kelime_takipli_models.dart';

/// Repository handling verse loading, audio source resolution, and playlist construction.
class KelimeTakipliAudioRepository {
  const KelimeTakipliAudioRepository();

  Future<LoadedTalimVerses> loadVerses({
    required TalimTargetType targetType,
    required int targetId,
    required int currentPageId,
    int? startAyah,
    int? endAyah,
  }) async {
    final loadedVerses = <QuranAyatModel>[];
    final loadedMeals = <String, String>{};

    try {
      switch (targetType) {
        case TalimTargetType.page:
          await _loadPage(currentPageId, loadedVerses, loadedMeals);
          break;
        case TalimTargetType.surah:
          await _loadSurahOrAshr(
            surahId: targetId,
            loadedVerses: loadedVerses,
            loadedMeals: loadedMeals,
          );
          break;
        case TalimTargetType.juz:
          await _loadJuz(targetId, loadedVerses, loadedMeals);
          break;
        case TalimTargetType.ashr:
          await _loadSurahOrAshr(
            surahId: targetId,
            startAyah: startAyah ?? 1,
            endAyah: endAyah ?? 999,
            loadedVerses: loadedVerses,
            loadedMeals: loadedMeals,
          );
          break;
      }
    } catch (e) {
      debugPrint('[KelimeTakipliAudioRepository] Error loading verses: $e');
    }

    return LoadedTalimVerses(verses: loadedVerses, meals: loadedMeals);
  }

  Future<void> _loadPage(
    int pageId,
    List<QuranAyatModel> loadedVerses,
    Map<String, String> loadedMeals,
  ) async {
    final pageData = await QuranPageRepository.getPage(pageId);
    loadedVerses.addAll(pageData.quranAyats);
    for (final m in pageData.mealAyats) {
      loadedMeals['${m.sureId}_${m.ayetId}'] = m.ayetText;
    }
  }

  Future<void> _loadSurahOrAshr({
    required int surahId,
    int? startAyah,
    int? endAyah,
    required List<QuranAyatModel> loadedVerses,
    required Map<String, String> loadedMeals,
  }) async {
    final (startPage, endPage) =
        SurahDataProvider.getSurahDiyanetPageRange(surahId);
    for (int p = startPage; p <= endPage; p++) {
      final pData = await QuranPageRepository.getPage(p);
      for (final a in pData.quranAyats) {
        final inAyahRange = startAyah == null ||
            (a.ayetId >= startAyah && a.ayetId <= (endAyah ?? 999));
        if (a.sureId == surahId &&
            inAyahRange &&
            !loadedVerses.any((v) => v.sureId == a.sureId && v.ayetId == a.ayetId)) {
          loadedVerses.add(a);
        }
      }
      for (final m in pData.mealAyats) {
        final inAyahRange = startAyah == null ||
            (m.ayetId >= startAyah && m.ayetId <= (endAyah ?? 999));
        if (m.sureId == surahId && inAyahRange) {
          loadedMeals['${m.sureId}_${m.ayetId}'] = m.ayetText;
        }
      }
    }
  }

  Future<void> _loadJuz(
    int juzNumber,
    List<QuranAyatModel> loadedVerses,
    Map<String, String> loadedMeals,
  ) async {
    final (startPage, endPage) = AudioSyncService.getJuzPageRange(juzNumber);
    for (int p = startPage; p <= endPage; p++) {
      final pData = await QuranPageRepository.getPage(p);
      for (final a in pData.quranAyats) {
        if (!loadedVerses.any((v) => v.sureId == a.sureId && v.ayetId == a.ayetId)) {
          loadedVerses.add(a);
        }
      }
      for (final m in pData.mealAyats) {
        loadedMeals['${m.sureId}_${m.ayetId}'] = m.ayetText;
      }
    }
  }

  AudioSource createAyahAudioSource(
    String soundsDirPath,
    int surahId,
    int ayahId, {
    int? pageId,
  }) {
    final localPath =
        '$soundsDirPath${Platform.pathSeparator}audio_${surahId}_$ayahId.mp3';
    final localFile = File(localPath);
    if (AudioDownloadService.isValidDiyanetAudioFile(localFile)) {
      return AudioSource.file(localPath);
    }
    final url =
        AudioDownloadService.getDiyanetAudioUrl(surahId, ayahId, pageId: pageId);
    return AudioSource.uri(Uri.parse(url));
  }

  Future<bool> isScopeDownloaded(List<QuranAyatModel> verses) async {
    if (verses.isEmpty) return false;
    try {
      final dir = await AudioDownloadService.getSoundsDirectory();
      return verses.every(
        (v) => AudioDownloadService.isAudioFileDownloaded(
          dir.path,
          v.sureId,
          v.ayetId,
        ),
      );
    } catch (e) {
      debugPrint('[KelimeTakipliAudioRepository] isScopeDownloaded error: $e');
      return false;
    }
  }

  (List<TalimPlaylistItemMeta>, int) buildPlaylist({
    required List<QuranAyatModel> verses,
    required int startVerseIndex,
    required int repeatMode,
    required bool includeInitialBesmele,
    required int seekMs,
    required bool Function(QuranAyatModel, {required bool isSessionStart})
        shouldPlayBesmele,
  }) {
    final metas = <TalimPlaylistItemMeta>[];
    int initialQueueIndex = 0;
    final repeatCount = (repeatMode == 3 || repeatMode == 5) ? repeatMode : 1;

    for (int i = 0; i < verses.length; i++) {
      final v = verses[i];
      final isStartVerse = (i == startVerseIndex);
      final wantBesmele = isStartVerse
          ? (includeInitialBesmele &&
              seekMs == 0 &&
              shouldPlayBesmele(v, isSessionStart: true))
          : shouldPlayBesmele(v, isSessionStart: false);

      final firstIdxForThisVerse = metas.length;
      if (wantBesmele) {
        metas.add(TalimPlaylistItemMeta(verseIndex: i, isBesmele: true));
        unawaited(AudioDownloadService.ensureVerseDownloaded(1, 1, pageId: 1));
      }

      final firstAyahQueueIdx = metas.length;
      for (int r = 0; r < repeatCount; r++) {
        metas.add(
          TalimPlaylistItemMeta(
            verseIndex: i,
            isBesmele: false,
            repeatIteration: r,
          ),
        );
      }

      if (isStartVerse) {
        initialQueueIndex = (wantBesmele && seekMs == 0)
            ? firstIdxForThisVerse
            : firstAyahQueueIdx;
      }
    }
    return (metas, initialQueueIndex);
  }

  String resolveScreenTitle({
    required TalimTargetType targetType,
    required int targetId,
    required int currentPageId,
    int? startAyah,
    int? endAyah,
    String? customTitle,
  }) {
    if (customTitle != null && customTitle.isNotEmpty) return customTitle;
    if (targetType == TalimTargetType.page) {
      final juz = SurahDataProvider.getJuzForPage(currentPageId);
      return 'Sayfa $currentPageId • $juz. Cüz';
    }
    if (targetType == TalimTargetType.surah) {
      final surah = SurahDataProvider.surahs.firstWhere(
        (s) => s.id == targetId,
        orElse: () => SurahDataProvider.surahs.first,
      );
      return '${surah.id}. ${surah.name} Sûresi (${surah.ayetSayisi} Âyet)';
    }
    if (targetType == TalimTargetType.juz) {
      return '$targetId. Cüz Dinleme Talimi';
    }
    final surah = SurahDataProvider.surahs.firstWhere(
      (s) => s.id == targetId,
      orElse: () => SurahDataProvider.surahs.first,
    );
    final sAyah = startAyah ?? 1;
    final eAyah = endAyah ?? surah.ayetSayisi;
    return '${surah.name} Sûresi ($sAyah-$eAyah. Âyetler)';
  }
}
