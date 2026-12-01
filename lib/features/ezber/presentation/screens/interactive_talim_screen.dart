import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../data/talim_progress_repository.dart';
import '../../domain/interactive_talim_models.dart';
import '../../domain/talim_audio_controller.dart';
import '../../domain/verse_chunker_service.dart';
import '../widgets/talim_scaffold_widgets.dart';
import '../widgets/talim_sesli_and_resital_views.dart';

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
  final TalimProgressRepository _progressRepo = const TalimProgressRepository();

  bool _isLoading = true;
  List<QuranAyatModel> _verses = [];
  int _currentVerseIndex = 0;

  List<VerseChunk> _chunks = [];
  int _currentChunkIndex = 0;

  int _totalQuestions = 0;
  int _correctAnswers = 0;

  Color? _flashColor;
  double _flashOpacity = 0.0;

  List<String> _constructedWords = [];
  List<String> _wordPool = [];
  String _maskedVerseText = '';
  List<TalimBlankOption> _blankOptions = [];
  List<TalimVerseOption> _nextVerseOptions = [];
  bool _lastBaglamaWasCorrect = false;

  bool _isResitalActive = false;
  int _resitalScore = 0;
  bool _isPromotionAchieved = false;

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
      final pageData = await QuranPageRepository.getPage(widget.pageNumber);
      if (!mounted) return;
      setState(() {
        _verses = pageData.quranAyats;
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
      _nextVerseOptions = [];
    });

    switch (_modeMeta.normalizedMode) {
      case 'Yazarak':
        final shuffled = List<String>.from(currentChunk.words)..shuffle();
        setState(() => _wordPool = shuffled);
        break;
      case 'Bosluk':
        final q = TalimQuestionGenerator.buildBlankQuestion(
          chunk: currentChunk,
          allVerses: _verses,
        );
        if (q != null) {
          setState(() {
            _maskedVerseText = q.maskedText;
            _blankOptions = q.options;
          });
        }
        break;
      case 'Baglama':
        _setupBaglamaMode(currentVerse);
        break;
      default:
        break;
    }
  }

  void _setupBaglamaMode(QuranAyatModel currentVerse) {
    final nextIdx = _currentVerseIndex + 1;
    if (nextIdx >= _verses.length) {
      _advanceToNext();
      return;
    }
    final options = TalimQuestionGenerator.buildBaglamaOptions(
      targetVerse: _verses[nextIdx],
      allVerses: _verses,
    );
    setState(() => _nextVerseOptions = options);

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

    if (nextExpectedIdx < currentChunk.words.length &&
        currentChunk.words[nextExpectedIdx] == word) {
      HapticService.countTap();
      setState(() {
        _wordPool.remove(word);
        _constructedWords.add(word);
        _totalQuestions++;
        _correctAnswers++;
      });

      final currentVerse = _verses[_currentVerseIndex];
      _audioController.playWordSlice(
        currentVerse.sureId,
        currentVerse.ayetId,
        nextExpectedIdx + 1,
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
      setState(() => _totalQuestions++);
    }
  }

  void _onConstructedWordTapped(String word) {
    setState(() {
      _constructedWords.remove(word);
      _wordPool.add(word);
    });
  }

  Future<void> _onBlankOptionSelected(TalimBlankOption option) async {
    if (option.isSelected || !mounted) return;
    setState(() {
      option.isSelected = true;
      _totalQuestions++;
    });

    if (option.isCorrectTarget) {
      HapticService.roundCompleted();
      _triggerFlash(const Color(0xFF10B981));
      setState(() => _correctAnswers++);
      final currentVerse = _verses[_currentVerseIndex];
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await _audioController.playVerseAudioAndWait(
        currentVerse.sureId,
        currentVerse.ayetId,
        pageNumber: widget.pageNumber,
      );
      if (mounted) _advanceToNext();
    } else {
      HapticService.selectionClick();
      _triggerFlash(const Color(0xFFEF4444));
      for (final opt in _blankOptions) {
        if (opt.isCorrectTarget) opt.isRevealed = true;
      }
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) _advanceToNext();
    }
  }

  Future<void> _onNextVerseOptionSelected(TalimVerseOption option) async {
    if (option.isSelected || !mounted) return;
    setState(() {
      option.isSelected = true;
      _totalQuestions++;
    });

    if (option.isTarget) {
      _lastBaglamaWasCorrect = true;
      HapticService.roundCompleted();
      _triggerFlash(const Color(0xFF10B981));
      setState(() => _correctAnswers++);
      await _audioController.playVerseAudioAndWait(
        option.verse.sureId,
        option.verse.ayetId,
        pageNumber: widget.pageNumber,
      );
      if (mounted) _advanceToNext();
    } else {
      _lastBaglamaWasCorrect = false;
      HapticService.selectionClick();
      _triggerFlash(const Color(0xFFEF4444));
      for (final opt in _nextVerseOptions) {
        if (opt.isTarget) opt.isRevealed = true;
      }
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) _advanceToNext();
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

  Future<void> _showResitalSummary() async {
    if (!mounted) return;
    final score = _totalQuestions > 0
        ? ((_correctAnswers / _totalQuestions) * 100).round()
        : 100;
    final isPromotion = score >= 70;

    setState(() {
      _isResitalActive = true;
      _resitalScore = score;
      _isPromotionAchieved = isPromotion;
    });

    if (!isPromotion) return;
    try {
      final db = ref.read(databaseProvider);
      final currentVerse = _verses.isNotEmpty ? _verses[0] : null;
      await _progressRepo.promotePageToHas(
        db: db,
        pageNumber: widget.pageNumber,
        surahId: currentVerse?.sureId ?? 1,
      );
    } catch (e) {
      debugPrint('[InteractiveTalimScreen] DB update error: $e');
    }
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final meta = _modeMeta;
    final bg = isDark ? const Color(0xFF0F1714) : const Color(0xFFF7FAF8);
    final cardBg = isDark ? const Color(0xFF1A2621) : Colors.white;
    final primaryText =
        isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText =
        isDark ? const Color(0xFFA2B5AD) : const Color(0xFF5E756C);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: bg,
        body: Center(child: CircularProgressIndicator(color: meta.color)),
      );
    }

    final currentVerse =
        _verses.isNotEmpty && _currentVerseIndex < _verses.length
            ? _verses[_currentVerseIndex]
            : null;
    final currentChunk =
        _chunks.isNotEmpty && _currentChunkIndex < _chunks.length
            ? _chunks[_currentChunkIndex]
            : null;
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
                  surahName: currentVerse?.sure?.sureNameTurkish ??
                      SurahDataProvider.getSurahNameForPage(widget.pageNumber),
                  juzNo: currentVerse?.sure?.cuz ??
                      SurahDataProvider.getJuzForPage(widget.pageNumber),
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
                      borderStroke: isDark
                          ? const Color(0xFF2C3E37)
                          : const Color(0xFFDCE8E3),
                      primaryTextColor: primaryText,
                      secondaryTextColor: secondaryText,
                      arabicFont: arabicFont,
                      constructedWords: _constructedWords,
                      wordPool: _wordPool,
                      maskedVerseText: _maskedVerseText,
                      blankOptions: _blankOptions,
                      currentVerse: currentVerse,
                      nextVerseOptions: _nextVerseOptions,
                      sesliDisplayText:
                          currentChunk?.text ?? currentVerse?.ayetText ?? '',
                      isRecording: _audioController.isRecording,
                      hasUserRecording: _audioController.hasUserRecording,
                      isPlayingUserRecording:
                          _audioController.isPlayingUserRecording,
                      onConstructedWordTapped: _onConstructedWordTapped,
                      onWordPoolTapped: _onWordPoolTapped,
                      onBlankOptionSelected: _onBlankOptionSelected,
                      onNextVerseOptionSelected: _onNextVerseOptionSelected,
                      onTogglePlayRecording: _toggleUserRecording,
                      onPlayHafizAudio: () => _playCurrentVerseAudio(currentVerse),
                      onToggleRecord: _toggleRecording,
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
              color: (_flashColor ?? Colors.transparent)
                  .withValues(alpha: _flashOpacity),
            ),
          ),
          if (_isResitalActive)
            TalimResitalOverlay(
              isPromotionAchieved: _isPromotionAchieved,
              resitalScore: _resitalScore,
              cardBg: cardBg,
              primaryTextColor: primaryText,
              secondaryTextColor: secondaryText,
              onComplete: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}
