import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../data/talim_page_context_loader.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../domain/interactive_talim_models.dart';
import '../../domain/talim_audio_controller.dart';
import '../../domain/verse_chunker_service.dart';
import '../../providers/ezber_providers.dart';
import '../widgets/talim_fsrs_rating_overlay.dart';
import '../widgets/talim_scaffold_widgets.dart';

class InteractiveTalimScreen extends ConsumerStatefulWidget {
  final String modeKey; // 'Yazarak' | 'Bulmaca' | 'Bosluk' | 'Baglama' | 'Talim'
  final int pageNumber;
  final int initialVerseIndex;

  const InteractiveTalimScreen({
    super.key,
    required this.modeKey,
    required this.pageNumber,
    this.initialVerseIndex = 0,
  });

  @override
  ConsumerState<InteractiveTalimScreen> createState() =>
      _InteractiveTalimScreenState();
}

class _InteractiveTalimScreenState
    extends ConsumerState<InteractiveTalimScreen> {
  late final TalimAudioController _audioController;
  final VerseChunkerService _chunkerService = VerseChunkerService();

  bool _isLoading = true;
  List<QuranAyatModel> _verses = [];
  QuranAyatModel? _nextPageFirstVerse;
  List<QuranAyatModel> _distractorPool = [];
  int _currentVerseIndex = 0;

  List<VerseChunk> _chunks = [];
  int _currentChunkIndex = 0;

  int _totalQuestions = 0;
  int _correctAnswers = 0;
  final Set<int> _mistakeAyahs = {};

  Color? _flashColor;
  double _flashOpacity = 0.0;

  List<String> _constructedWords = [];
  List<String> _wordPool = [];
  BoslukDifficulty _boslukDifficulty = BoslukDifficulty.easy;
  TalimBlankQuestion? _blankQuestion;
  int _activeBlankStep = 0;
  final Map<int, String> _filledBlanks = {};
  String _maskedVerseText = '';
  List<TalimBlankOption> _blankOptions = [];
  List<TalimVerseOption> _nextVerseOptions = [];
  bool _isPageTransitionBaglama = false;
  bool _lastBaglamaWasCorrect = false;

  bool _isResitalActive = false;
  int _resitalScore = 0;
  bool _hasObjectiveScore = false;

  TalimModeMeta get _modeMeta => TalimModeMeta.fromKey(widget.modeKey);

  @override
  void initState() {
    super.initState();
    _audioController = TalimAudioController();
    _currentVerseIndex = widget.initialVerseIndex;
    _loadPageData();
  }

  @override
  void dispose() {
    _audioController.dispose();
    super.dispose();
  }

  Future<void> _loadPageData() async {
    setState(() => _isLoading = true);
    try {
      final ctx = await TalimPageContextLoader.load(widget.pageNumber);
      if (!mounted) return;
      setState(() {
        _verses = ctx.verses;
        _nextPageFirstVerse = ctx.nextPageFirstVerse;
        _distractorPool = ctx.distractorPool;
        if (_currentVerseIndex >= _verses.length) _currentVerseIndex = 0;
        _isLoading = false;
      });
      _setupCurrentVerseAndChunk();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ayet verileri yüklenemedi: $e')),
      );
    }
  }

  void _setupCurrentVerseAndChunk() {
    if (!mounted) return;
    if (_verses.isEmpty || _currentVerseIndex >= _verses.length) {
      _showResitalSummary();
      return;
    }

    final currentVerse = _verses[_currentVerseIndex];
    _chunks = _chunkerService.chunkVerse(
      currentVerse.ayetText,
      maxWordThreshold: 15,
      targetFallbackChunkSize: 10,
    );
    if (_currentChunkIndex >= _chunks.length) _currentChunkIndex = 0;
    final currentChunk = _chunks[_currentChunkIndex];

    setState(() {
      _constructedWords = [];
      _wordPool = [];
      _blankOptions = [];
      _blankQuestion = null;
      _activeBlankStep = 0;
      _filledBlanks.clear();
      _nextVerseOptions = [];
      _isPageTransitionBaglama = false;
    });

    switch (_modeMeta.normalizedMode) {
      case 'Yazarak':
        final shuffled = List<String>.from(currentChunk.words)..shuffle();
        setState(() => _wordPool = shuffled);
        break;
      case 'Bosluk':
        _setupBoslukQuestion(currentChunk);
        break;
      case 'Baglama':
        _setupBaglamaMode(currentVerse);
        break;
      default:
        break;
    }
  }

  void _setupBoslukQuestion(VerseChunk chunk) {
    final pool = _distractorPool.isNotEmpty ? _distractorPool : _verses;
    final q = TalimQuestionGenerator.buildBlankQuestion(
      chunk: chunk,
      allVerses: pool,
      difficulty: _boslukDifficulty,
    );
    if (q == null) return;
    setState(() {
      _blankQuestion = q;
      _activeBlankStep = 0;
      _filledBlanks.clear();
      _maskedVerseText = q.maskedText;
      _blankOptions = q.options;
    });
  }

  void _setupBaglamaMode(QuranAyatModel currentVerse) {
    final nextIdx = _currentVerseIndex + 1;
    final isTransition = nextIdx >= _verses.length;
    final target = isTransition ? _nextPageFirstVerse : _verses[nextIdx];
    if (target == null) {
      _showResitalSummary();
      return;
    }
    final pool = _distractorPool.isNotEmpty ? _distractorPool : _verses;
    final options = TalimQuestionGenerator.buildBaglamaOptions(
      targetVerse: target,
      allVerses: pool,
    );
    setState(() {
      _nextVerseOptions = options;
      _isPageTransitionBaglama = isTransition;
    });

    if (!_lastBaglamaWasCorrect || _currentVerseIndex == 0) {
      _audioController.playVerseAudio(
        currentVerse.sureId,
        currentVerse.ayetId,
        pageNumber: widget.pageNumber,
      );
    }
  }

  void _triggerFlash(Color color) {
    if (!mounted) return;
    setState(() {
      _flashColor = color;
      _flashOpacity = 0.35;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _flashOpacity = 0.0);
    });
  }

  Future<void> _onWordPoolTapped(String word) async {
    if (!mounted) return;
    final currentChunk = _chunks[_currentChunkIndex];
    final nextExpectedIdx = _constructedWords.length;
    final currentVerse = _verses[_currentVerseIndex];

    if (nextExpectedIdx < currentChunk.words.length &&
        currentChunk.words[nextExpectedIdx] == word) {
      HapticService.countTap();
      setState(() {
        _wordPool.remove(word);
        _constructedWords.add(word);
        _totalQuestions++;
        _correctAnswers++;
      });

      final wordOffset = _chunks
          .take(_currentChunkIndex)
          .fold<int>(0, (sum, c) => sum + c.words.length);
      _audioController.playWordSlice(
        currentVerse.sureId,
        currentVerse.ayetId,
        wordOffset + nextExpectedIdx + 1,
      );

      if (_constructedWords.length == currentChunk.words.length) {
        _triggerFlash(const Color(0xFF10B981));
        HapticService.roundCompleted();
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        await _audioController.playVerseAudioAndWait(
          currentVerse.sureId,
          currentVerse.ayetId,
          pageNumber: widget.pageNumber,
        );
        if (mounted) _advanceToNext();
      }
    } else {
      HapticService.selectionClick();
      _triggerFlash(const Color(0xFFEF4444));
      setState(() {
        _totalQuestions++;
        _mistakeAyahs.add(currentVerse.ayetId);
      });
    }
  }

  void _onConstructedWordTapped(String word) {
    setState(() {
      _constructedWords.remove(word);
      _wordPool.add(word);
    });
  }

  String _renderBoslukProgressText(TalimBlankQuestion q) {
    final rendered = List<String>.from(q.words);
    for (int b = 0; b < q.blankIndices.length; b++) {
      final wordIdx = q.blankIndices[b];
      rendered[wordIdx] = _filledBlanks[b] ?? '(${b + 1}) ____';
    }
    return rendered.join(' ');
  }

  Future<void> _onBlankOptionSelected(TalimBlankOption option) async {
    final q = _blankQuestion;
    if (q == null || !mounted || _activeBlankStep >= q.blankIndices.length) return;
    final currentVerse = _verses[_currentVerseIndex];
    final expectedWord = q.words[q.blankIndices[_activeBlankStep]];
    setState(() => _totalQuestions++);

    if (option.text == expectedWord) {
      HapticService.roundCompleted();
      _triggerFlash(const Color(0xFF10B981));
      setState(() {
        option.isSelected = true;
        _correctAnswers++;
        _filledBlanks[_activeBlankStep] = expectedWord;
        _activeBlankStep++;
        _maskedVerseText = _renderBoslukProgressText(q);
      });
      if (_activeBlankStep >= q.blankIndices.length) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        await _audioController.playVerseAudioAndWait(currentVerse.sureId, currentVerse.ayetId, pageNumber: widget.pageNumber);
        if (mounted) _advanceToNext();
      }
      return;
    }

    HapticService.selectionClick();
    _triggerFlash(const Color(0xFFEF4444));
    setState(() {
      _mistakeAyahs.add(currentVerse.ayetId);
      for (final opt in _blankOptions) {
        if (opt.text == expectedWord) opt.isRevealed = true;
      }
      _filledBlanks[_activeBlankStep] = expectedWord;
      _activeBlankStep++;
      _maskedVerseText = _renderBoslukProgressText(q);
    });
    if (_activeBlankStep >= q.blankIndices.length) {
      await Future.delayed(const Duration(milliseconds: 1100));
      if (mounted) _advanceToNext();
    }
  }

  Future<void> _onNextVerseOptionSelected(TalimVerseOption option) async {
    if (option.isSelected || !mounted) return;
    final currentVerse = _verses[_currentVerseIndex];
    setState(() {
      option.isSelected = true;
      _totalQuestions++;
    });

    if (option.isTarget) {
      _lastBaglamaWasCorrect = true;
      HapticService.roundCompleted();
      _triggerFlash(const Color(0xFF10B981));
      setState(() => _correctAnswers++);
      final targetPage = _isPageTransitionBaglama ? widget.pageNumber + 1 : widget.pageNumber;
      await _audioController.playVerseAudioAndWait(option.verse.sureId, option.verse.ayetId, pageNumber: targetPage);
    } else {
      _lastBaglamaWasCorrect = false;
      HapticService.selectionClick();
      _triggerFlash(const Color(0xFFEF4444));
      setState(() => _mistakeAyahs.add(currentVerse.ayetId));
      for (final opt in _nextVerseOptions) {
        if (opt.isTarget) opt.isRevealed = true;
      }
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 1100));
    }
    if (!mounted) return;
    if (_isPageTransitionBaglama) {
      _showResitalSummary();
    } else {
      _advanceToNext();
    }
  }

  void _advanceToNext() {
    if (!mounted) return;
    if (_currentChunkIndex < _chunks.length - 1 &&
        _modeMeta.normalizedMode != 'Baglama') {
      setState(() => _currentChunkIndex++);
      _setupCurrentVerseAndChunk();
    } else if (_currentVerseIndex < _verses.length - 1) {
      setState(() {
        _currentVerseIndex++;
        _currentChunkIndex = 0;
      });
      _setupCurrentVerseAndChunk();
    } else {
      _showResitalSummary();
    }
  }

  void _showResitalSummary() {
    if (!mounted) return;
    final hasScore = _totalQuestions > 0;
    final score = hasScore
        ? ((_correctAnswers / _totalQuestions) * 100).round()
        : 0;
    setState(() {
      _isResitalActive = true;
      _resitalScore = score;
      _hasObjectiveScore = hasScore;
    });
  }

  Future<void> _submitFsrsAndExit(HifzReviewGrade grade) async {
    try {
      final currentVerse = _verses.isNotEmpty ? _verses.first : null;
      await ref.read(ezberNotifierProvider).submitFsrsReview(
            pageId: widget.pageNumber,
            surahId: currentVerse?.sureId,
            grade: grade,
            mistakeAyahs: _mistakeAyahs.toList(),
          );
    } catch (e) {
      debugPrint('[InteractiveTalimScreen] FSRS update error: $e');
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _toggleUserRecording() async {
    await _audioController.togglePlayUserRecording();
    if (mounted) setState(() {});
  }

  void _playCurrentVerseAudio(QuranAyatModel? verse) {
    if (verse == null) return;
    _audioController.playVerseAudio(
      verse.sureId,
      verse.ayetId,
      pageNumber: widget.pageNumber,
    );
  }

  Future<void> _toggleRecording() async {
    if (_audioController.isRecording) {
      await _audioController.stopVoiceRecording();
    } else {
      await _audioController.startVoiceRecording();
    }
    if (mounted) setState(() {});
  }

  Future<void> _shareUserRecording() async {
    final path = _audioController.userRecordingPath;
    if (path == null || !File(path).existsSync()) return;
    await Share.shareXFiles(
      [XFile(path)],
      text: 'Zikirce Tilavet / Arz Kaydım · Sayfa ${widget.pageNumber}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final meta = _modeMeta;
    final bg = isDark ? const Color(0xFF0F1714) : const Color(0xFFF7FAF8);
    final cardBg = isDark ? const Color(0xFF1A2621) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF5E756C);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: bg,
        body: Center(child: CircularProgressIndicator(color: meta.color)),
      );
    }

    final currentVerse = _verses.isNotEmpty && _currentVerseIndex < _verses.length ? _verses[_currentVerseIndex] : null;
    final currentChunk = _chunks.isNotEmpty && _currentChunkIndex < _chunks.length ? _chunks[_currentChunkIndex] : null;
    final totalChunks = _chunks.isNotEmpty ? _chunks.length : 1;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TalimTopHeaderBar(
                  surahName: currentVerse?.sure?.sureNameTurkish ?? SurahDataProvider.getSurahNameForPage(widget.pageNumber),
                  juzNo: currentVerse?.sure?.cuz ?? SurahDataProvider.getJuzForPage(widget.pageNumber),
                  pageNumber: widget.pageNumber,
                  currentChunkNo: (_currentChunkIndex + 1).clamp(1, totalChunks),
                  totalChunks: totalChunks,
                  meta: meta,
                  primaryTextColor: primaryText,
                  secondaryTextColor: secondaryText,
                  onBack: () => Navigator.of(context).pop(),
                ),
                TalimModeIndicatorPill(meta: meta),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    child: TalimModeSwitcher(
                      normalizedMode: meta.normalizedMode,
                      cardBg: cardBg,
                      borderStroke: isDark ? const Color(0xFF2C3E37) : const Color(0xFFDCE8E3),
                      primaryTextColor: primaryText,
                      secondaryTextColor: secondaryText,
                      arabicFont: arabicFont,
                      constructedWords: _constructedWords,
                      wordPool: _wordPool,
                      maskedVerseText: _maskedVerseText,
                      blankOptions: _blankOptions,
                      boslukDifficulty: _boslukDifficulty,
                      activeBlankStep: _activeBlankStep,
                      totalBlanks: _blankQuestion?.blankIndices.length ?? 1,
                      currentVerse: currentVerse,
                      nextVerseOptions: _nextVerseOptions,
                      isPageTransitionBaglama: _isPageTransitionBaglama,
                      pageNumber: widget.pageNumber,
                      sesliDisplayText: currentChunk?.text ?? currentVerse?.ayetText ?? '',
                      isRecording: _audioController.isRecording,
                      hasUserRecording: _audioController.hasUserRecording,
                      isPlayingUserRecording: _audioController.isPlayingUserRecording,
                      onConstructedWordTapped: _onConstructedWordTapped,
                      onWordPoolTapped: _onWordPoolTapped,
                      onBoslukDifficultyChanged: (d) {
                        setState(() => _boslukDifficulty = d);
                        if (currentChunk != null) _setupBoslukQuestion(currentChunk);
                      },
                      onBlankOptionSelected: _onBlankOptionSelected,
                      onNextVerseOptionSelected: _onNextVerseOptionSelected,
                      onTogglePlayRecording: _toggleUserRecording,
                      onPlayHafizAudio: () => _playCurrentVerseAudio(currentVerse),
                      onToggleRecord: _toggleRecording,
                      onShareRecording: _shareUserRecording,
                    ),
                  ),
                ),
                TalimAdvanceBottomBar(modeColor: meta.color, onAdvance: _advanceToNext),
              ],
            ),
          ),
          IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              color: (_flashColor ?? Colors.transparent).withValues(alpha: _flashOpacity),
            ),
          ),
          if (_isResitalActive)
            TalimFsrsRatingOverlay(
              pageNumber: widget.pageNumber,
              hasObjectiveScore: _hasObjectiveScore,
              objectiveScore: _resitalScore,
              currentStage: ref.read(hifzDailyQueueProvider).valueOrNull?.statusesByPage[widget.pageNumber]?.stage ?? HifzStage.ham,
              currentFsrs: ref.read(hifzDailyQueueProvider).valueOrNull?.statusesByPage[widget.pageNumber]?.fsrs ?? HifzFsrsState(pageId: widget.pageNumber),
              cardBg: cardBg,
              primaryTextColor: primaryText,
              secondaryTextColor: secondaryText,
              onSelectGrade: _submitFsrsAndExit,
              onExitWithoutSaving: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}
