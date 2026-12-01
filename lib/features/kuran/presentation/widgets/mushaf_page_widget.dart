import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/meal_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/services/tafseer_service.dart';
import '../../../../core/utils/quran_tracking_scroll_helper.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/kuran_providers.dart';
import 'mushaf_ayah_action_menu.dart';
import 'mushaf_ayah_span_composer.dart';
import 'mushaf_classic_surah_group.dart';
import 'mushaf_flowing_meal_group.dart';
import 'mushaf_meal_picker_and_toolbar.dart';
import 'mushaf_page_data_loader.dart';
import 'mushaf_page_palette.dart';
import 'mushaf_paper_frame.dart';
import 'mushaf_reading_mode.dart';
import 'mushaf_surah_ornaments.dart';
import 'mushaf_tafseer_body.dart';
import 'mushaf_tafseer_toolbar.dart';
import 'mushaf_verse_card_item.dart';
import 'quran_tracked_paragraph.dart';

export 'mushaf_reading_mode.dart';
export 'quran_reading_settings_modal.dart';

/// Tek Mushaf sayfasının okuma modlarını (`mushaf`, `ayatAndMeal`, `mealOnly`, `tafseer`) yöneten ince orkestratör.
class MushafPageWidget extends ConsumerStatefulWidget {
  final QuranPageData pageData;
  final bool isMealOnlyMode;
  final MushafReadingMode? readingMode;
  final bool? isActivePage;
  final bool? usePrimaryScrollController;
  final double viewportTopOverlayInset;
  final double? viewportBottomOverlayInset;
  final void Function(int surahId, int ayahId, int wordOrder)? onWordTap;
  final void Function(int surahId, int ayahId)? onAyahTapOverride;

  const MushafPageWidget({
    super.key,
    required this.pageData,
    this.isMealOnlyMode = false,
    this.readingMode,
    this.isActivePage,
    this.usePrimaryScrollController,
    this.viewportTopOverlayInset = 0.0,
    this.viewportBottomOverlayInset,
    this.onWordTap,
    this.onAyahTapOverride,
  });

  MushafReadingMode get effectiveMode =>
      readingMode ??
      (isMealOnlyMode ? MushafReadingMode.mealOnly : MushafReadingMode.mushaf);

  /// Klasik Mushaf sayfasında okunan âyetin arkaplanını renklendirmez; yalnızca Secde âyetleri için kehribar tonu döndürür.
  @visibleForTesting
  static Color resolveClassicMushafAyahBackgroundColor({
    required bool isSecdeAyah,
    required bool isDark,
  }) =>
      MushafPageHelpers.resolveClassicAyahBg(
        isSecdeAyah: isSecdeAyah,
        isDark: isDark,
      );

  static String mapStopCharacter(String char, String fontFamily) =>
      QuranWordHighlighter.mapStopCharacter(char, fontFamily);

  @override
  ConsumerState<MushafPageWidget> createState() => _MushafPageWidgetState();
}

class _MushafPageWidgetState extends ConsumerState<MushafPageWidget> {
  final MushafRecognizerPool _recognizerPool = MushafRecognizerPool();
  final Map<String, GlobalKey<QuranTrackedParagraphState>> _paragraphKeys = {};
  final Set<int> _expandedSurahInfoIds = {};
  String? _activeParagraphId;

  Map<String, String> _customMealsByKey = {};
  Map<String, List<MealComparisonEntry>> _comparativeMealsByKey = {};
  Map<String, String> _translitByKey = {};

  List<TafseerEntryResult> _pageTafseerEntries = [];
  Set<String> _downloadedTafseerIds = {};
  bool _isLoadingPageTafseer = false;
  bool _isCurrentTafseerDownloaded = false;
  bool _isDownloadingPageTafseer = false;
  double _pageTafseerDownloadProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _loadExtendedMealData();
    _loadPageTafseerData();
    _maybeScrollIfAudioActiveOnPage();
  }

  @override
  void didUpdateWidget(covariant MushafPageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed = oldWidget.pageData.pageNo != widget.pageData.pageNo ||
        oldWidget.effectiveMode != widget.effectiveMode;
    if (changed) {
      _paragraphKeys.clear();
      _activeParagraphId = null;
      _loadExtendedMealData();
      _loadPageTafseerData();
    }
    if (changed || widget.isActivePage != oldWidget.isActivePage) {
      _maybeScrollIfAudioActiveOnPage();
    }
  }

  @override
  void dispose() {
    _recognizerPool.disposeAll();
    super.dispose();
  }

  void _scrollToActiveMushafWord() {
    final isActive = widget.isActivePage ??
        (widget.pageData.pageNo == ref.read(currentMushafPageProvider));
    if (!isActive) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = _activeParagraphId != null
          ? _paragraphKeys[_activeParagraphId!]?.currentState
          : null;
      if (state == null || !state.mounted) return;
      final wordRect = state.activeWordRect;
      if (wordRect == null) return;
      final bottomInset = widget.viewportBottomOverlayInset ??
          ((!ref.read(isTvModeProvider) && widget.onWordTap == null) ? 88.0 : 0.0);
      QuranTrackingScrollHelper.ensureContextVisibleInViewport(
        state.context,
        targetSubRect: wordRect,
        topSafePadding: 14.0 + widget.viewportTopOverlayInset,
        bottomSafePadding: 18.0 + bottomInset,
        preferredAlignment: 0.26,
      );
    });
  }

  void _maybeScrollIfAudioActiveOnPage() {
    final isActive = widget.isActivePage ??
        (widget.pageData.pageNo == ref.read(currentMushafPageProvider));
    if (!isActive) return;
    final audio = ref.read(kuranAudioNotifierProvider);
    if (!audio.isPlaying && !audio.isLoading && audio.currentWordOrder <= 0) return;
    final match = widget.pageData.quranAyats.any(
      (a) => a.sureId == audio.currentSurahId && a.ayetId == audio.currentAyahId,
    );
    if (match) _scrollToActiveMushafWord();
  }

  Future<void> _loadExtendedMealData() async {
    if (widget.effectiveMode == MushafReadingMode.mushaf) return;
    final data = await MushafPageDataLoader.loadExtendedMealData(ref, widget.pageData);
    if (!mounted) return;
    setState(() {
      _customMealsByKey = data.customMealsByKey;
      _comparativeMealsByKey = data.comparativeMealsByKey;
      _translitByKey = data.translitByKey;
    });
  }

  Future<void> _loadPageTafseerData() async {
    if (widget.effectiveMode != MushafReadingMode.tafseer || !mounted) return;
    setState(() => _isLoadingPageTafseer = true);
    final data = await MushafPageDataLoader.loadPageTafseerData(ref, widget.pageData);
    if (!mounted) return;
    setState(() {
      _downloadedTafseerIds = data.downloadedIds;
      _isCurrentTafseerDownloaded = data.isCurrentDownloaded;
      _pageTafseerEntries = data.entries;
      _isLoadingPageTafseer = false;
    });
    if (!data.isCurrentDownloaded && !_isDownloadingPageTafseer) {
      _downloadPageTafseer(ref.read(activeTafseerSourceProvider));
    }
  }

  Future<void> _downloadPageTafseer(String sourceId) async {
    if (_isDownloadingPageTafseer) return;
    setState(() {
      _isDownloadingPageTafseer = true;
      _pageTafseerDownloadProgress = 0.03;
    });
    final ok = await MushafPageDataLoader.downloadPageTafseer(
      ref,
      sourceId,
      onProgress: (p) {
        if (mounted) setState(() => _pageTafseerDownloadProgress = p);
      },
    );
    if (!mounted) return;
    setState(() => _isDownloadingPageTafseer = false);
    if (ok) await _loadPageTafseerData();
  }

  void _registerListeners() {
    ref.listen<String>(activeMealSourceProvider, (_, __) => _loadExtendedMealData());
    ref.listen<bool>(isMealComparisonEnabledProvider, (_, __) => _loadExtendedMealData());
    ref.listen<List<String>>(comparisonMealSourcesProvider, (_, __) => _loadExtendedMealData());
    ref.listen<bool>(showTransliterationProvider, (_, __) => _loadExtendedMealData());
    ref.listen<String>(activeTafseerSourceProvider, (_, __) => _loadPageTafseerData());
    ref.listen<KuranAudioState>(kuranAudioNotifierProvider, (prev, next) {
      if (!next.isPlaying && !next.isLoading && next.currentWordOrder <= 0) return;
      if (prev?.currentWordOrder != next.currentWordOrder ||
          prev?.currentAyahId != next.currentAyahId ||
          prev?.currentSurahId != next.currentSurahId) {
        _scrollToActiveMushafWord();
      }
    });
  }

  void _openAyahMenu(
    QuranAyatModel ayat,
    MealAyatModel? meal,
    KuranAudioNotifier audioNotifier,
  ) {
    final key = '${ayat.sureId}:${ayat.ayetId}';
    showMushafAyahActionMenu(
      context: context,
      pageNo: widget.pageData.pageNo,
      ayat: ayat,
      meal: meal,
      customMealText: _customMealsByKey[key],
      audioNotifier: audioNotifier,
    );
  }

  Widget _composeSurahGroupWidget({
    required int groupIdx,
    required List<QuranAyatModel> group,
    required MushafReadingMode mode,
    required MushafPagePalette palette,
    required bool isDark,
    required bool isTvMode,
    required bool isShortPage,
    required bool isArrowTrackingMode,
    required String fontFamily,
    required ({double baseFontSize, double lineHeight}) typography,
    required KuranFontSettings kuranFonts,
    required bool isBoldArabic,
    required bool highlightDivineWords,
    required MealSourceInfo activeMealInfo,
    required bool isComparing,
    required String mealLayoutStyle,
    required KuranAudioState audioState,
    required KuranAudioNotifier audioNotifier,
  }) {
    final firstAyat = group.first;
    final sureMeta = firstAyat.sure;
    final expanded = sureMeta != null && _expandedSurahInfoIds.contains(sureMeta.sureId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (firstAyat.ayetId == 1 && sureMeta != null) ...[
          MushafSurahBanner(
            sure: sureMeta,
            isDark: isDark,
            fontFamily: fontFamily,
            showMealInfoToggle: mode != MushafReadingMode.mushaf,
            isIntroExpanded: expanded,
            onToggleIntro: () => setState(() {
              expanded
                  ? _expandedSurahInfoIds.remove(sureMeta.sureId)
                  : _expandedSurahInfoIds.add(sureMeta.sureId);
            }),
          ),
          if (mode != MushafReadingMode.mushaf &&
              (sureMeta.mealInfo ?? '').trim().isNotEmpty &&
              expanded)
            MushafSurahIntroCard(
              sureMeta: sureMeta,
              isDark: isDark,
              tezhipGold: palette.tezhipGold,
              primaryTextColor: palette.primaryTextColor,
            ),
          if (sureMeta.besmeleVisible && sureMeta.sureId != 1 && sureMeta.sureId != 9)
            mode == MushafReadingMode.mealOnly
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Rahmân ve Rahîm olan Allah’ın adıyla',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, fontStyle: FontStyle.italic, color: palette.headerFooterTextColor),
                    ),
                  )
                : MushafBesmeleWidget(isDark: isDark, fontFamily: fontFamily),
          const SizedBox(height: 8),
        ],
        if (mode == MushafReadingMode.mealOnly && mealLayoutStyle == 'book' && !isComparing)
          MushafFlowingBookMealGroup(
            pageData: widget.pageData,
            group: group,
            customMealsByKey: _customMealsByKey,
            recognizerPool: _recognizerPool,
            isDark: isDark,
            primaryTextColor: palette.primaryTextColor,
            secondaryTextColor: palette.secondaryTextColor,
            headerFooterTextColor: palette.headerFooterTextColor,
            tezhipGold: palette.tezhipGold,
            mealFontSize: kuranFonts.mealFontSize,
            onTapAyah: (a, m) => _openAyahMenu(a, m, audioNotifier),
          )
        else if (mode != MushafReadingMode.mushaf)
          for (final ayat in group)
            MushafVerseCardItem(
              pageData: widget.pageData,
              ayat: ayat,
              showArabicVerse: mode == MushafReadingMode.ayatAndMeal,
              isDark: isDark,
              isTvMode: isTvMode,
              isArrowTrackingMode: isArrowTrackingMode,
              fontFamily: fontFamily,
              arabicFontSize: typography.baseFontSize,
              mealFontSize: kuranFonts.mealFontSize,
              lineHeight: typography.lineHeight,
              isBoldArabic: isBoldArabic,
              highlightDivineWords: highlightDivineWords,
              waqfColor: palette.waqfColor,
              tezhipGold: palette.tezhipGold,
              primaryTextColor: palette.primaryTextColor,
              secondaryTextColor: palette.secondaryTextColor,
              headerFooterTextColor: palette.headerFooterTextColor,
              activeMealInfo: activeMealInfo,
              isComparing: isComparing,
              audioState: audioState,
              audioNotifier: audioNotifier,
              customMealsByKey: _customMealsByKey,
              comparativeMealsByKey: _comparativeMealsByKey,
              translitByKey: _translitByKey,
              recognizerPool: _recognizerPool,
              paragraphKeys: _paragraphKeys,
              onRegisterActiveParagraph: (id) => _activeParagraphId = id,
              onWordTap: widget.onWordTap,
            )
        else
          MushafClassicSurahGroup(
            pageData: widget.pageData,
            groupIndex: groupIdx,
            group: group,
            isShortPage: isShortPage,
            isDark: isDark,
            isTvMode: isTvMode,
            isArrowTrackingMode: isArrowTrackingMode,
            fontFamily: fontFamily,
            baseFontSize: typography.baseFontSize,
            lineHeight: typography.lineHeight,
            isBoldArabic: isBoldArabic,
            highlightDivineWords: highlightDivineWords,
            primaryTextColor: palette.primaryTextColor,
            waqfColor: palette.waqfColor,
            audioState: audioState,
            recognizerPool: _recognizerPool,
            paragraphKeys: _paragraphKeys,
            onRegisterActiveParagraph: (id) => _activeParagraphId = id,
            onWordTap: widget.onWordTap,
            onTapAyah: (a, m) => widget.onAyahTapOverride != null
                ? widget.onAyahTapOverride!(a.sureId, a.ayetId)
                : _openAyahMenu(a, m, audioNotifier),
          ),
        const SizedBox(height: 6),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    _recognizerPool.disposeAll();
    _activeParagraphId = null;
    _registerListeners();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = MushafPagePalette.of(isDark);
    final isTvMode = ref.watch(isTvModeProvider);
    final isArrow = ref.watch(settingsProvider.select((s) => s.wordTrackingMode == 'arrow'));
    final audioState = ref.watch(kuranAudioNotifierProvider);
    final audioNotifier = ref.read(kuranAudioNotifierProvider.notifier);
    final fontFamily = ref.watch(quranFontFamilyProvider);
    final typography = MushafPageHelpers.resolveTypography(
      pageData: widget.pageData,
      isTvMode: isTvMode,
      rawBaseFontSize: ref.watch(quranFontSizeProvider),
      rawLineHeight: ref.watch(quranLineHeightProvider),
    );
    final isActive = widget.isActivePage ??
        (widget.pageData.pageNo == ref.watch(currentMushafPageProvider));
    final highlightDivine = ref.watch(highlightDivineWordsProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final activeMealInfo = MealService.getSourceInfo(ref.watch(activeMealSourceProvider));
    final isComparing = ref.watch(isMealComparisonEnabledProvider);
    final mealLayout = ref.watch(mealLayoutStyleProvider);
    final kuranFonts = ref.watch(kuranFontSettingsProvider);
    final mode = widget.effectiveMode;
    final groups = MushafPageHelpers.groupAyatsBySurah(widget.pageData.quranAyats);
    final isShort = widget.pageData.pageNo <= 2 || widget.pageData.quranAyats.length <= 7;

    return Container(
      color: palette.pageBg,
      child: Column(
        children: [
          if (mode == MushafReadingMode.ayatAndMeal || mode == MushafReadingMode.mealOnly)
            MushafMealControlToolbar(
              pageData: widget.pageData,
              customMealsByKey: _customMealsByKey,
              mode: mode,
              activeMealInfo: activeMealInfo,
              isComparing: isComparing,
              mealLayoutStyle: mealLayout,
              isDark: isDark,
              tezhipGold: palette.tezhipGold,
              headerFooterTextColor: palette.headerFooterTextColor,
              primaryTextColor: palette.primaryTextColor,
              secondaryTextColor: palette.secondaryTextColor,
            )
          else if (mode == MushafReadingMode.tafseer)
            MushafTafseerControlToolbar(
              downloadedTafseerIds: _downloadedTafseerIds,
              isDark: isDark,
              tezhipGold: palette.tezhipGold,
              headerFooterTextColor: palette.headerFooterTextColor,
              primaryTextColor: palette.primaryTextColor,
              secondaryTextColor: palette.secondaryTextColor,
              onReloadTafseer: _loadPageTafseerData,
            ),
          Expanded(
            child: mode == MushafReadingMode.tafseer
                ? MushafPageTafseerBody(
                    pageData: widget.pageData,
                    entries: _pageTafseerEntries,
                    isLoading: _isLoadingPageTafseer,
                    isDownloading: _isDownloadingPageTafseer,
                    downloadProgress: _pageTafseerDownloadProgress,
                    isCurrentDownloaded: _isCurrentTafseerDownloaded,
                    isDark: isDark,
                    fontFamily: fontFamily,
                    arabicFontSize: typography.baseFontSize,
                    mealFontSize: kuranFonts.mealFontSize,
                    tezhipGold: palette.tezhipGold,
                    primaryTextColor: palette.primaryTextColor,
                    secondaryTextColor: palette.secondaryTextColor,
                    headerFooterTextColor: palette.headerFooterTextColor,
                    onDownloadSource: _downloadPageTafseer,
                  )
                : MushafPaperFrame(
                    pageData: widget.pageData,
                    mode: mode,
                    palette: palette,
                    isDark: isDark,
                    isTvMode: isTvMode,
                    isActivePage: isActive,
                    usePrimaryScrollController: widget.usePrimaryScrollController,
                    pageGroupsWidgets: [
                      for (int i = 0; i < groups.length; i++)
                        _composeSurahGroupWidget(
                          groupIdx: i,
                          group: groups[i],
                          mode: mode,
                          palette: palette,
                          isDark: isDark,
                          isTvMode: isTvMode,
                          isShortPage: isShort,
                          isArrowTrackingMode: isArrow,
                          fontFamily: fontFamily,
                          typography: typography,
                          kuranFonts: kuranFonts,
                          isBoldArabic: isBoldArabic,
                          highlightDivineWords: highlightDivine,
                          activeMealInfo: activeMealInfo,
                          isComparing: isComparing,
                          mealLayoutStyle: mealLayout,
                          audioState: audioState,
                          audioNotifier: audioNotifier,
                        ),
                    ],
                  ),
          ),
          if (!isTvMode)
            MushafBottomPageStrip(pageNo: widget.pageData.pageNo, isDark: isDark, palette: palette),
        ],
      ),
    );
  }
}
