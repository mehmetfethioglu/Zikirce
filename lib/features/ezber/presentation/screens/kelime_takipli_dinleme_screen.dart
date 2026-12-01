import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../../../core/services/audio_download_service.dart';
import '../../../../core/services/audio_sync_service.dart';
import '../../../../core/services/ios_now_playing_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/utils/quran_tracking_scroll_helper.dart';
import '../../../kuran/presentation/widgets/synchronized_arabic_ayah_wrap.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/kelime_takipli_audio_repository.dart';
import '../../domain/kelime_takipli_models.dart';
import '../../domain/kelime_takipli_sync_clock.dart';
import '../widgets/kelime_takipli_app_bar.dart';
import '../widgets/kelime_takipli_body_view.dart';
import '../widgets/kelime_takipli_completion_sheets.dart';
import '../widgets/kelime_takipli_session_actions.dart';

export '../../domain/kelime_takipli_models.dart';

class KelimeTakipliDinlemeScreen extends ConsumerStatefulWidget {
  final TalimTargetType targetType;
  final int targetId; // Page: 1-604, Surah: 1-114, Juz: 1-30
  final int initialVerseIndex;
  final int? startAyah;
  final int? endAyah;
  final String? customTitle;

  const KelimeTakipliDinlemeScreen({
    super.key,
    required this.targetType,
    required this.targetId,
    this.initialVerseIndex = 0,
    this.startAyah,
    this.endAyah,
    this.customTitle,
  });

  @override
  ConsumerState<KelimeTakipliDinlemeScreen> createState() =>
      _KelimeTakipliDinlemeScreenState();
}

class _KelimeTakipliDinlemeScreenState
    extends ConsumerState<KelimeTakipliDinlemeScreen> {
  final KelimeTakipliAudioRepository _repo = const KelimeTakipliAudioRepository();
  final KelimeTakipliSyncClock _clock = KelimeTakipliSyncClock();
  final AudioPlayer _player = AudioPlayer();
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};
  final GlobalKey _activeWordKey = GlobalKey();

  bool _isLoading = true;
  List<QuranAyatModel> _verses = [];
  Map<String, String> _meals = {};
  List<TalimPlaylistItemMeta> _playlistItems = [];

  int _currentVerseIndex = 0;
  int _activeWordOrder = 0;
  int _activeWordDurationMs = 500;
  bool _isPlaying = false;
  bool _isAudioBuffering = false;
  bool _isPlayingBesmele = false;
  double _playbackSpeed = 1.0;
  int _repeatMode = 1; // 1 = Once, 3 = 3x, 5 = 5x, 0 = Infinite
  bool _isScopeLoopEnabled = false;
  bool _autoAdvancePage = true;
  late int _currentPageId;
  bool _showMeal = true;
  bool _maskingMode = false;
  double _fontSize = 26.0;
  bool _isBatchDownloading = false;
  bool _isCurrentScopeDownloaded = false;
  bool _hasMarkedSurahAsCompleted = false;
  int _lastHandledQueueIndex = -1;
  int _queueGeneration = 0;
  bool _isAdvancingWindowsItem = false;
  Timer? _wordSyncTimer;
  StreamSubscription? _posSub;
  StreamSubscription? _playerStateSub;
  StreamSubscription<int?>? _currentIndexSub;

  @override
  void initState() {
    super.initState();
    _currentPageId = widget.targetId;
    _fontSize = ref.read(quranFontSizeProvider);
    IosNowPlayingService.setRemoteCommandCallback(_handleRemoteCommand);
    _initDataAndPlayer();
  }

  void _handleRemoteCommand(String cmd) {
    if (!mounted) return;
    if (cmd == 'play' && !_isPlaying) _togglePlayPause();
    if (cmd == 'pause' && _isPlaying) _togglePlayPause();
    if (cmd == 'togglePlayPause') _togglePlayPause();
    if (cmd == 'next') _goToVerse(_isPlayingBesmele ? _currentVerseIndex : _currentVerseIndex + 1);
    if (cmd == 'previous') _goToVerse(_isPlayingBesmele ? _currentVerseIndex : _currentVerseIndex - 1);
  }

  Future<void> _initDataAndPlayer() async {
    await AudioSyncService.initialize();
    await _loadVerses();
    _checkScopeDownloaded();
    _initAudioListeners();
    if (_verses.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    _currentVerseIndex = widget.initialVerseIndex.clamp(0, _verses.length - 1);
    if (!mounted) return;
    setState(() => _isLoading = false);
    await _buildAndPlayQueue(_currentVerseIndex, includeInitialBesmele: true);
  }

  Future<void> _loadVerses() async {
    final loaded = await _repo.loadVerses(
      targetType: widget.targetType,
      targetId: widget.targetId,
      currentPageId: _currentPageId,
      startAyah: widget.startAyah,
      endAyah: widget.endAyah,
    );
    _verses = loaded.verses;
    _meals = loaded.meals;
    _verseKeys.clear();
    for (int i = 0; i < _verses.length; i++) {
      _verseKeys[i] = GlobalKey();
    }
  }

  void _tickWordSync() {
    if (!mounted || _isAdvancingWindowsItem || _isPlayingBesmele) return;
    if ((!_isPlaying && !_player.playing) || _verses.isEmpty || _currentVerseIndex >= _verses.length) return;
    final verse = _verses[_currentVerseIndex];
    final words = QuranAyahWordParser.parse(verse.ayetText);
    final pureWords = words.map((w) => w.pureWord).toList();
    final ms = _clock.effectivePositionMs(player: _player, isAdvancing: _isAdvancingWindowsItem, playbackSpeed: _playbackSpeed);
    final activeWord = AudioSyncService.getActiveWordOrder(verse.sureId, verse.ayetId, ms, renderedWordCount: words.length, ayahWords: pureWords);
    if (activeWord == _activeWordOrder || !mounted) return;
    final wordDur = AudioSyncService.getWordDurationMs(verse.sureId, verse.ayetId, activeWord, ayahWords: pureWords, trackDurationMs: _player.duration?.inMilliseconds);
    setState(() {
      _activeWordOrder = activeWord;
      _activeWordDurationMs = wordDur;
    });
    _scrollToActiveWord();
  }

  void _initAudioListeners() {
    _posSub = _player.createPositionStream(steps: 1000, minPeriod: const Duration(milliseconds: 16), maxPeriod: const Duration(milliseconds: 24)).listen((_) => _tickWordSync());
    _wordSyncTimer?.cancel();
    _wordSyncTimer = Timer.periodic(const Duration(milliseconds: 20), (_) => _tickWordSync());
    _playerStateSub = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      final wasPlaying = _isPlaying;
      final isBuffering = state.processingState == ProcessingState.buffering || state.processingState == ProcessingState.loading;
      if (state.playing && state.processingState == ProcessingState.ready) {
        if (!_clock.verseStopwatch.isRunning) _clock.verseStopwatch.start();
      } else if (_clock.verseStopwatch.isRunning) {
        _clock.verseStopwatch.stop();
      }
      setState(() {
        _isPlaying = state.playing;
        _isAudioBuffering = isBuffering;
      });
      if (wasPlaying != state.playing) _syncNowPlaying();
      if (state.processingState == ProcessingState.completed && !_isAdvancingWindowsItem) _advanceQueueOnComplete();
    });
  }

  void _advanceQueueOnComplete() {
    _isAdvancingWindowsItem = true;
    if (_repeatMode == 0 && !_isPlayingBesmele) {
      unawaited(_playWindowsSingleQueueItem(_lastHandledQueueIndex));
    } else if (_lastHandledQueueIndex >= 0 && _lastHandledQueueIndex + 1 < _playlistItems.length) {
      unawaited(_playWindowsSingleQueueItem(_lastHandledQueueIndex + 1));
    } else {
      _isAdvancingWindowsItem = false;
      _handlePlaylistCompleted();
    }
  }

  void _syncNowPlaying() {
    if (_verses.isEmpty || _currentVerseIndex >= _verses.length) return;
    KelimeTakipliSessionActions.updateNowPlaying(
      verse: _verses[_currentVerseIndex],
      isPlayingBesmele: _isPlayingBesmele,
      isPlaying: _isPlaying,
      screenTitle: _getScreenTitle(),
      durationMs: _player.duration?.inMilliseconds ?? 0,
      positionMs: _player.position.inMilliseconds,
      speed: _playbackSpeed,
    );
  }

  void _handlePlaylistCompleted() {
    if (_isScopeLoopEnabled) {
      _buildAndPlayQueue(0, includeInitialBesmele: true);
    } else if (widget.targetType == TalimTargetType.page && _autoAdvancePage && _currentPageId < 604) {
      _loadAndPlayNextPage();
    } else {
      setState(() {
        _isPlaying = false;
        _isPlayingBesmele = false;
        _activeWordOrder = 0;
      });
      IosNowPlayingService.clearNowPlaying();
      if (widget.targetType == TalimTargetType.surah) _handleSurahCompleted();
    }
  }

  Future<void> _handleSurahCompleted() async {
    if (_hasMarkedSurahAsCompleted || widget.targetType != TalimTargetType.surah) return;
    final done = await KelimeTakipliSessionActions.completeSurahSession(context, ref, targetSurahId: widget.targetId);
    if (done && mounted) setState(() => _hasMarkedSurahAsCompleted = true);
  }

  Future<void> _loadAndPlayNextPage() async {
    if (_currentPageId >= 604) {
      setState(() => _isPlaying = false);
      IosNowPlayingService.clearNowPlaying();
      return;
    }
    await IosNowPlayingService.beginTransitionTask();
    _currentPageId++;
    setState(() {
      _isLoading = true;
      _activeWordOrder = 0;
    });
    await _loadVerses();
    _checkScopeDownloaded();
    if (_verses.isNotEmpty && mounted) {
      _currentVerseIndex = 0;
      setState(() => _isLoading = false);
      if (_scrollController.hasClients) _scrollController.jumpTo(0.0);
      final firstStartsNewSurah = _verses.first.ayetId == 1 && _verses.first.sureId != 1 && _verses.first.sureId != 9;
      await _buildAndPlayQueue(0, includeInitialBesmele: firstStartsNewSurah);
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  bool _shouldPlayBesmeleForVerse(QuranAyatModel verse, {required bool isSessionStart}) {
    if (!ref.read(settingsProvider).isPlayBesmeleOnStartEnabled) return false;
    if ((verse.sureId == 1 && verse.ayetId == 1) || verse.sureId == 9) return false;
    return isSessionStart || verse.ayetId == 1;
  }

  void _applyInitialWordSyncForVerse(QuranAyatModel verse, int seekMs) {
    final pureWords = QuranAyahWordParser.parse(verse.ayetText).map((w) => w.pureWord).toList();
    final initialWord = seekMs > 0
        ? AudioSyncService.getActiveWordOrder(verse.sureId, verse.ayetId, seekMs.toDouble(), renderedWordCount: pureWords.length, ayahWords: pureWords)
        : 1;
    final firstWordDur = AudioSyncService.getWordDurationMs(verse.sureId, verse.ayetId, initialWord, ayahWords: pureWords, trackDurationMs: _player.duration?.inMilliseconds);
    setState(() {
      _activeWordOrder = initialWord;
      _activeWordDurationMs = firstWordDur;
    });
  }

  Future<void> _playWindowsSingleQueueItem(int qIdx, {int seekMs = 0, bool useFallbackCdn = false}) async {
    if (qIdx < 0 || qIdx >= _playlistItems.length || _verses.isEmpty) {
      _isAdvancingWindowsItem = false;
      return;
    }
    final myGen = ++_queueGeneration;
    _isAdvancingWindowsItem = true;
    final meta = _playlistItems[qIdx];
    final prevVerseIndex = _currentVerseIndex;
    final wasPlayingBesmele = _isPlayingBesmele;
    _lastHandledQueueIndex = qIdx;
    _isPlayingBesmele = meta.isBesmele;
    _currentVerseIndex = meta.verseIndex;
    _clock.reset(seekMs: seekMs, isPlaying: false, player: _player, isBuffering: _isAudioBuffering);
    if (mounted) setState(() => _activeWordOrder = meta.isBesmele ? 0 : 1);

    try {
      final soundsDir = await AudioDownloadService.getSoundsDirectory();
      final verse = _verses[meta.verseIndex];
      final targetSurah = meta.isBesmele ? 1 : verse.sureId;
      final targetAyah = meta.isBesmele ? 1 : verse.ayetId;
      final targetPage = meta.isBesmele ? 1 : verse.page;
      await AudioDownloadService.ensureVerseDownloaded(targetSurah, targetAyah, pageId: targetPage).timeout(const Duration(milliseconds: 1800), onTimeout: () => null);
      if (!mounted || myGen != _queueGeneration) return;
      final source = _repo.createAyahAudioSource(soundsDir.path, targetSurah, targetAyah, pageId: targetPage);
      if (_player.playing) await _player.pause();
      await _player.setLoopMode(LoopMode.off);
      await _player.setAudioSource(source, initialPosition: seekMs > 0 ? Duration(milliseconds: seekMs) : Duration.zero);
      if (!mounted || myGen != _queueGeneration) return;
      await _player.setSpeed(_playbackSpeed);
      _clock.reset(seekMs: seekMs, isPlaying: true, player: _player, isBuffering: _isAudioBuffering);
      _isAdvancingWindowsItem = false;
      if (!meta.isBesmele && mounted) _applyInitialWordSyncForVerse(verse, seekMs);
      unawaited(_player.play());
      if (!meta.isBesmele) {
        _scrollToActiveVerse();
        if (prevVerseIndex != _currentVerseIndex || wasPlayingBesmele) {
          KelimeTakipliSessionActions.prefetchUpcomingVerses(_verses, _currentVerseIndex);
        }
      }
      _syncNowPlaying();
    } catch (e) {
      _isAdvancingWindowsItem = false;
      debugPrint('[KelimeTakipliDinlemeScreen] Single item playback error: $e');
      if (!useFallbackCdn && myGen == _queueGeneration) {
        await _playWindowsSingleQueueItem(qIdx, seekMs: seekMs, useFallbackCdn: true);
      }
    }
  }

  Future<void> _buildAndPlayQueue(int startVerseIndex, {required bool includeInitialBesmele, int seekMs = 0, bool useFallbackCdn = false}) async {
    if (_verses.isEmpty || startVerseIndex < 0 || startVerseIndex >= _verses.length) return;
    final myQueueGen = ++_queueGeneration;
    if (mounted) {
      setState(() {
        _isAudioBuffering = true;
        _activeWordOrder = 0;
      });
    }
    try {
      if (ref.read(kuranAudioNotifierProvider).isPlaying) await ref.read(kuranAudioNotifierProvider.notifier).stop();
    } catch (e) {
      debugPrint('[kelime_takipli_dinleme_screen.dart] suppressed error: $e');
    }
    await AudioSyncService.configureAudioSession();
    await IosNowPlayingService.beginTransitionTask();
    final (metas, initialQueueIndex) = _repo.buildPlaylist(verses: _verses, startVerseIndex: startVerseIndex, repeatMode: _repeatMode, includeInitialBesmele: includeInitialBesmele, seekMs: seekMs, shouldPlayBesmele: _shouldPlayBesmeleForVerse);
    if (!mounted || myQueueGen != _queueGeneration) return;
    _playlistItems = metas;
    KelimeTakipliSessionActions.prefetchUpcomingVerses(_verses, startVerseIndex);
    await _playWindowsSingleQueueItem(initialQueueIndex, seekMs: seekMs, useFallbackCdn: useFallbackCdn);
  }

  Future<void> _prepareAndPlayVerse(int verseIndex, {int seekMs = 0}) async {
    if (verseIndex < 0 || verseIndex >= _verses.length) return;
    final targetQIdx = _playlistItems.indexWhere((m) => m.verseIndex == verseIndex && !m.isBesmele && m.repeatIteration == 0);
    if (targetQIdx != -1) {
      await _playWindowsSingleQueueItem(targetQIdx, seekMs: seekMs);
    } else {
      await _buildAndPlayQueue(verseIndex, includeInitialBesmele: false, seekMs: seekMs);
    }
  }

  void _goToVerse(int index) {
    if (index >= 0 && index < _verses.length) _prepareAndPlayVerse(index);
  }

  void _scrollToActiveVerse() {
    if (!mounted || _verses.isEmpty) return;
    QuranTrackingScrollHelper.scrollToVerseCard(scrollController: _scrollController, verseKeys: _verseKeys, targetIndex: _currentVerseIndex, totalCount: _verses.length, activeWordKey: _activeWordKey, preferActiveWord: _activeWordOrder > 1, topSafePadding: 14.0, bottomSafePadding: 18.0);
  }

  void _scrollToActiveWord() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) QuranTrackingScrollHelper.ensureContextVisibleInViewport(_activeWordKey.currentContext, topSafePadding: 14.0, bottomSafePadding: 18.0, preferredAlignment: 0.26);
      });

  void _togglePlayPause() {
    if (_isPlaying) {
      _clock.verseStopwatch.stop();
      _player.pause();
    } else if (_player.processingState == ProcessingState.completed || _player.processingState == ProcessingState.idle) {
      _buildAndPlayQueue(_currentVerseIndex, includeInitialBesmele: false);
    } else {
      AudioSyncService.configureAudioSession();
      _clock.verseStopwatch.start();
      _player.play();
    }
  }

  void _cyclePlaybackSpeed() {
    const speeds = [0.75, 1.0, 1.25, 1.5];
    final newSpeed = speeds[(speeds.indexOf(_playbackSpeed) + 1) % speeds.length];
    _clock.verseSeekAnchorMs = _clock.effectivePositionMs(player: _player, isAdvancing: _isAdvancingWindowsItem, playbackSpeed: _playbackSpeed);
    _clock.verseStopwatch.reset();
    if (_isPlaying && !_isAudioBuffering) _clock.verseStopwatch.start();
    setState(() => _playbackSpeed = newSpeed);
    _player.setSpeed(newSpeed);
    _syncNowPlaying();
  }

  void _cycleRepeatMode() {
    const nextMap = {1: 3, 3: 5, 5: 0, 0: 1};
    setState(() => _repeatMode = nextMap[_repeatMode] ?? 1);
    _buildAndPlayQueue(_currentVerseIndex, includeInitialBesmele: false, seekMs: _clock.effectivePositionMs(player: _player, isAdvancing: _isAdvancingWindowsItem, playbackSpeed: _playbackSpeed).toInt());
  }

  void _onWordTapped(int verseIndex, int wordOrder) {
    final verse = _verses[verseIndex];
    final pureWords = QuranAyahWordParser.parse(verse.ayetText).map((w) => w.pureWord).toList();
    final ts = AudioSyncService.getWordTimestamp(verse.sureId, verse.ayetId, wordOrder, ayahWords: pureWords);
    final seekTarget = ts != null ? (ts.startTime - 25.0).clamp(0.0, 999999.0).toInt() : 0;
    if (!_isPlayingBesmele && verseIndex == _currentVerseIndex && _player.duration != null && ts != null) {
      final wordDur = AudioSyncService.getWordDurationMs(verse.sureId, verse.ayetId, wordOrder, ayahWords: pureWords, trackDurationMs: _player.duration?.inMilliseconds);
      _clock.reset(seekMs: seekTarget, isPlaying: true, player: _player, isBuffering: _isAudioBuffering);
      setState(() {
        _activeWordOrder = wordOrder;
        _activeWordDurationMs = wordDur;
      });
      _player.seek(Duration(milliseconds: seekTarget));
      if (!_isPlaying) _player.play();
      _scrollToActiveWord();
    } else {
      _prepareAndPlayVerse(verseIndex, seekMs: seekTarget);
    }
  }

  Future<void> _checkScopeDownloaded() async {
    final allExist = await _repo.isScopeDownloaded(_verses);
    if (mounted) setState(() => _isCurrentScopeDownloaded = allExist);
  }

  Future<void> _handleDownloadCurrentScope() async {
    if (_verses.isEmpty) return;
    setState(() => _isBatchDownloading = true);
    final success = await KelimeTakipliSessionActions.downloadScopeAudio(context, verses: _verses, screenTitle: _getScreenTitle());
    if (!mounted) return;
    setState(() {
      _isBatchDownloading = false;
      _isCurrentScopeDownloaded = success;
    });
  }

  String _getScreenTitle() => _repo.resolveScreenTitle(targetType: widget.targetType, targetId: widget.targetId, currentPageId: _currentPageId, startAyah: widget.startAyah, endAyah: widget.endAyah, customTitle: widget.customTitle);

  void _showStatusSnack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));

  void _toggleScopeLoop() {
    setState(() => _isScopeLoopEnabled = !_isScopeLoopEnabled);
    if (_repeatMode != 0) _player.setLoopMode(_isScopeLoopEnabled ? LoopMode.all : LoopMode.off);
    _showStatusSnack(_isScopeLoopEnabled ? 'Bölüm Döngüsü Açık: Bölüm bitince baştan tekrar başlayacak.' : 'Bölüm Döngüsü Kapalı: Bölüm bitince tilavet duracak.');
  }

  @override
  void dispose() {
    IosNowPlayingService.setRemoteCommandCallback(null);
    IosNowPlayingService.clearNowPlaying();
    _wordSyncTimer?.cancel();
    _clock.stopAll();
    _currentIndexSub?.cancel();
    _posSub?.cancel();
    _playerStateSub?.cancel();
    _player.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF161B22) : const Color(0xFFFFFFFF);
    final primaryText = isDark ? const Color(0xFFE6EDF3) : const Color(0xFF1F2937);
    final secondaryText = isDark ? const Color(0xFF8B949E) : const Color(0xFF6B7280);
    final fontFamily = ref.watch(arabicFontFamilyProvider);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1117) : const Color(0xFFFAF8F2),
      appBar: KelimeTakipliAppBar(
        title: _getScreenTitle(), targetType: widget.targetType, autoAdvancePage: _autoAdvancePage,
        isBatchDownloading: _isBatchDownloading, isCurrentScopeDownloaded: _isCurrentScopeDownloaded,
        showMeal: _showMeal, maskingMode: _maskingMode, cardBg: cardBg,
        primaryTextColor: primaryText, secondaryTextColor: secondaryText,
        onBack: () => Navigator.of(context).pop(),
        onToggleAutoAdvance: () {
          setState(() => _autoAdvancePage = !_autoAdvancePage);
          _showStatusSnack(_autoAdvancePage ? 'Sayfa bitince sonraki sayfaya devam edilecek.' : 'Sadece bu sayfa okunacak.');
        },
        onDownloadScope: _handleDownloadCurrentScope,
        onToggleMeal: () => setState(() => _showMeal = !_showMeal),
        onToggleMasking: () => setState(() => _maskingMode = !_maskingMode),
        onOpenFontSlider: () => showKelimeTakipliFontSizeSheet(context, initialFontSize: _fontSize, fontFamily: fontFamily, onChanged: (v) => setState(() => _fontSize = v)),
      ),
      body: KelimeTakipliBodyView(
        isLoading: _isLoading, targetType: widget.targetType, verses: _verses, meals: _meals,
        verseKeys: _verseKeys, scrollController: _scrollController, activeWordKey: _activeWordKey,
        currentVerseIndex: _currentVerseIndex, activeWordOrder: _activeWordOrder,
        activeWordDurationMs: _activeWordDurationMs, playbackSpeed: _playbackSpeed,
        repeatMode: _repeatMode, isPlaying: _isPlaying, isAudioBuffering: _isAudioBuffering,
        isPlayingBesmele: _isPlayingBesmele, isScopeLoopEnabled: _isScopeLoopEnabled,
        hasMarkedSurahAsCompleted: _hasMarkedSurahAsCompleted, showMeal: _showMeal,
        maskingMode: _maskingMode, isDark: isDark, fontFamily: fontFamily, fontSize: _fontSize,
        isBoldArabic: ref.watch(isBoldArabicProvider),
        isArrowTracking: ref.watch(settingsProvider.select((s) => s.wordTrackingMode == 'arrow')),
        cardBg: cardBg, primaryText: primaryText, secondaryText: secondaryText,
        borderStroke: isDark ? const Color(0xFF30363D) : const Color(0xFFE5E7EB),
        onWordTap: _onWordTapped, onAyahMarkerTap: (i) => _prepareAndPlayVerse(i),
        onVersePlayOrPause: (i) => i == _currentVerseIndex ? _togglePlayPause() : _goToVerse(i),
        onMarkSurahCompleted: _handleSurahCompleted, onCyclePlaybackSpeed: _cyclePlaybackSpeed,
        onCycleRepeatMode: _cycleRepeatMode, onPreviousVerse: _currentVerseIndex > 0 ? () => _goToVerse(_currentVerseIndex - 1) : null,
        onTogglePlayPause: _togglePlayPause, onNextVerse: _currentVerseIndex < _verses.length - 1 ? () => _goToVerse(_currentVerseIndex + 1) : null,
        onToggleScopeLoop: _toggleScopeLoop,
      ),
    );
  }
}
