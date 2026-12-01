import '../../../core/constants/surah_data_provider.dart';
import '../../../core/services/quran_page_repository.dart';

/// Mukabele oynatma kuyruğundaki tek bir parça (Besmele veya Âyet) meta verisi.
class MukabeleQueueItemMeta {
  final int verseIndex;
  final bool isBesmele;

  const MukabeleQueueItemMeta({
    required this.verseIndex,
    required this.isBesmele,
  });
}

/// Mukabele ekranının salt okunur oynatma ve sayfa durumu anlık görüntüsü.
class MukabelePlaybackSnapshot {
  final int currentPage;
  final bool isLoading;
  final bool isPlaying;
  final bool isBuffering;
  final bool isPlayingBesmele;
  final bool isPageTransitioning;
  final String? transitionBannerText;
  final double playbackSpeed;
  final List<QuranAyatModel> pageVerses;
  final Map<String, String> pageMeals;
  final int currentVerseIndex;
  final int activeWordOrder;
  final int activeWordDurationMs;
  final bool hasAudioClockStartedForVerse;
  final int? savedTvSyncOffsetMs;

  const MukabelePlaybackSnapshot({
    this.currentPage = 1,
    this.isLoading = true,
    this.isPlaying = false,
    this.isBuffering = false,
    this.isPlayingBesmele = false,
    this.isPageTransitioning = false,
    this.transitionBannerText,
    this.playbackSpeed = 1.0,
    this.pageVerses = const [],
    this.pageMeals = const {},
    this.currentVerseIndex = 0,
    this.activeWordOrder = 0,
    this.activeWordDurationMs = 500,
    this.hasAudioClockStartedForVerse = false,
    this.savedTvSyncOffsetMs,
  });

  QuranAyatModel? get currentVerse =>
      pageVerses.isNotEmpty && currentVerseIndex < pageVerses.length
          ? pageVerses[currentVerseIndex]
          : null;

  int get juzNo => (currentPage / 20).ceil().clamp(1, 30);

  String get surahName =>
      currentVerse?.sure?.sureNameTurkish ?? 'Kuran-ı Kerim';

  MukabelePlaybackSnapshot copyWith({
    int? currentPage,
    bool? isLoading,
    bool? isPlaying,
    bool? isBuffering,
    bool? isPlayingBesmele,
    bool? isPageTransitioning,
    String? transitionBannerText,
    bool clearTransitionBanner = false,
    double? playbackSpeed,
    List<QuranAyatModel>? pageVerses,
    Map<String, String>? pageMeals,
    int? currentVerseIndex,
    int? activeWordOrder,
    int? activeWordDurationMs,
    bool? hasAudioClockStartedForVerse,
    int? savedTvSyncOffsetMs,
    bool clearSavedTvSyncOffset = false,
  }) {
    return MukabelePlaybackSnapshot(
      currentPage: currentPage ?? this.currentPage,
      isLoading: isLoading ?? this.isLoading,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      isPlayingBesmele: isPlayingBesmele ?? this.isPlayingBesmele,
      isPageTransitioning: isPageTransitioning ?? this.isPageTransitioning,
      transitionBannerText: clearTransitionBanner
          ? null
          : (transitionBannerText ?? this.transitionBannerText),
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      pageVerses: pageVerses ?? this.pageVerses,
      pageMeals: pageMeals ?? this.pageMeals,
      currentVerseIndex: currentVerseIndex ?? this.currentVerseIndex,
      activeWordOrder: activeWordOrder ?? this.activeWordOrder,
      activeWordDurationMs: activeWordDurationMs ?? this.activeWordDurationMs,
      hasAudioClockStartedForVerse:
          hasAudioClockStartedForVerse ?? this.hasAudioClockStartedForVerse,
      savedTvSyncOffsetMs: clearSavedTvSyncOffset
          ? null
          : (savedTvSyncOffsetMs ?? this.savedTvSyncOffsetMs),
    );
  }
}

/// Mukabele başlangıç sayfası, Besmele kararı ve sayfa kuyruğu planlayıcısı.
class MukabeleQueuePlanner {
  const MukabeleQueuePlanner._();

  /// Aktif hatim, cüz veya initialPage bilgisinden 1..605 aralığında sayfa belirler.
  static int resolveInitialPage({
    required int initialPage,
    int? initialJuz,
    int? activeHatimCompletedPages,
  }) {
    int start = initialPage;
    if (initialJuz != null && initialJuz >= 1 && initialJuz <= 30) {
      start = SurahDataProvider.getJuzStartPage(initialJuz);
    } else if (activeHatimCompletedPages != null &&
        activeHatimCompletedPages > 0) {
      start = (activeHatimCompletedPages + 1).clamp(1, 605);
    }
    return start.clamp(1, 605);
  }

  /// İlgili âyet için session başlangıcı veya sûre başında Besmele okunup okunmayacağını belirler.
  static bool shouldPlayBesmeleForVerse(
    QuranAyatModel verse, {
    required bool isSessionStart,
    required bool isBesmeleSettingEnabled,
  }) {
    if (!isBesmeleSettingEnabled) return false;
    if (verse.sureId == 1 && verse.ayetId == 1) return false;
    if (verse.sureId == 9) return false;
    return isSessionStart || verse.ayetId == 1;
  }

  /// Sayfadaki âyetler için Besmele + Âyet oynatma kuyruğunu ve başlangıç indeksini oluşturur.
  static ({
    List<MukabeleQueueItemMeta> items,
    int initialQueueIndex,
    bool needsBesmeleDownload,
  }) buildPageQueue(
    List<QuranAyatModel> verses, {
    required int startVerseIndex,
    required bool includeInitialBesmele,
    required int seekMs,
    required bool isBesmeleSettingEnabled,
  }) {
    final metas = <MukabeleQueueItemMeta>[];
    int initialQueueIndex = 0;
    bool needsBesmeleDownload = false;

    for (int i = 0; i < verses.length; i++) {
      final verse = verses[i];
      final isStartVerse = (i == startVerseIndex);
      final wantBesmele = isStartVerse
          ? (includeInitialBesmele &&
              seekMs == 0 &&
              shouldPlayBesmeleForVerse(
                verse,
                isSessionStart: true,
                isBesmeleSettingEnabled: isBesmeleSettingEnabled,
              ))
          : shouldPlayBesmeleForVerse(
              verse,
              isSessionStart: false,
              isBesmeleSettingEnabled: isBesmeleSettingEnabled,
            );

      final firstIdxForThisVerse = metas.length;
      if (wantBesmele) {
        metas.add(MukabeleQueueItemMeta(verseIndex: i, isBesmele: true));
        needsBesmeleDownload = true;
      }

      final firstAyahQueueIdx = metas.length;
      metas.add(MukabeleQueueItemMeta(verseIndex: i, isBesmele: false));

      if (isStartVerse) {
        initialQueueIndex = (wantBesmele && seekMs == 0)
            ? firstIdxForThisVerse
            : firstAyahQueueIdx;
      }
    }

    return (
      items: metas,
      initialQueueIndex: initialQueueIndex,
      needsBesmeleDownload: needsBesmeleDownload,
    );
  }
}
