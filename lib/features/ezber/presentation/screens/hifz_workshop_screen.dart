import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../domain/hifz_workshop_engine.dart';
import '../../domain/talim_audio_controller.dart';
import '../../providers/ezber_providers.dart';
import '../widgets/hifz_workshop_echo_view.dart';
import '../widgets/hifz_workshop_mask_view.dart';
import '../widgets/hifz_workshop_stage_views.dart';
import '../widgets/talim_fsrs_rating_overlay.dart';

/// Four-stage guided memorization workshop: Meal -> Echo -> Cumulative Chain -> Masked Arz.
class HifzWorkshopScreen extends ConsumerStatefulWidget {
  final int pageNumber;
  final HifzWorkshopStage initialStage;

  const HifzWorkshopScreen({
    super.key,
    required this.pageNumber,
    this.initialStage = HifzWorkshopStage.mealAsinalik,
  });

  @override
  ConsumerState<HifzWorkshopScreen> createState() => _HifzWorkshopScreenState();
}

class _HifzWorkshopScreenState extends ConsumerState<HifzWorkshopScreen> {
  late final TalimAudioController _audioController;
  bool _isLoading = true;
  List<QuranAyatModel> _verses = [];
  QuranAyatModel? _nextPageFirstVerse;
  Map<String, String> _mealMap = {};

  late HifzWorkshopStage _stage;
  int _echoVerseIndex = 0;
  int _echoRepeatTarget = 3;
  int _echoCurrentRepeat = 1;
  double _echoSpeed = 1.0;
  bool _isEchoPauseEnabled = true;
  bool _isEchoRunning = false;
  bool _isWaitingEcho = false;
  double _echoProgress = 0.0;
  int _echoSessionToken = 0;
  Timer? _echoCountdownTimer;

  List<CumulativeChainStep> _chainSteps = [];
  int _chainStepIndex = 0;
  bool _isPlayingChain = false;
  int _chainToken = 0;

  HifzMaskLevel _maskLevel = HifzMaskLevel.light35;
  final Set<String> _revealedWordKeys = {};
  final Set<int> _mistakeAyahs = {};
  bool _isRatingOverlayVisible = false;

  @override
  void initState() {
    super.initState();
    _audioController = TalimAudioController();
    _stage = widget.initialStage;
    _loadData();
  }

  @override
  void dispose() {
    _echoCountdownTimer?.cancel();
    _echoSessionToken++;
    _chainToken++;
    _audioController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final pageData = await QuranPageRepository.getPage(widget.pageNumber);
      QuranAyatModel? nextFirst;
      if (widget.pageNumber < 604) {
        final nextPage = await QuranPageRepository.getPage(widget.pageNumber + 1);
        if (nextPage.quranAyats.isNotEmpty) {
          nextFirst = nextPage.quranAyats.first;
        }
      }
      if (!mounted) return;
      final meals = {
        for (final m in pageData.mealAyats) '${m.sureId}_${m.ayetId}': m.ayetText,
      };
      setState(() {
        _verses = pageData.quranAyats;
        _nextPageFirstVerse = nextFirst;
        _mealMap = meals;
        _chainSteps = HifzWorkshopEngine.buildCumulativeChainSteps(
          verseCount: _verses.length,
          includePageEndUlama: nextFirst != null,
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sayfa verileri yüklenemedi: $e')),
      );
    }
  }

  void _stopAllPlayback() {
    _echoSessionToken++;
    _chainToken++;
    _echoCountdownTimer?.cancel();
    _audioController.stopAll();
    if (mounted) {
      setState(() {
        _isEchoRunning = false;
        _isWaitingEcho = false;
        _echoProgress = 0.0;
        _isPlayingChain = false;
      });
    }
  }

  void _switchStage(HifzWorkshopStage target) {
    _stopAllPlayback();
    setState(() => _stage = target);
  }

  Future<void> _toggleEchoLoop() async {
    if (_isEchoRunning) {
      _stopAllPlayback();
      return;
    }
    if (_verses.isEmpty) return;
    final token = ++_echoSessionToken;
    setState(() {
      _isEchoRunning = true;
      _isWaitingEcho = false;
      _echoCurrentRepeat = 1;
    });

    while (mounted && token == _echoSessionToken && _echoVerseIndex < _verses.length) {
      final verse = _verses[_echoVerseIndex];
      for (int rep = 1; rep <= _echoRepeatTarget; rep++) {
        if (!mounted || token != _echoSessionToken) return;
        setState(() {
          _echoCurrentRepeat = rep;
          _isWaitingEcho = false;
          _echoProgress = 0.0;
        });

        final startedAt = DateTime.now();
        await _audioController.playVerseAudioAndWait(
          verse.sureId,
          verse.ayetId,
          pageNumber: widget.pageNumber,
          speed: _echoSpeed,
        );
        if (!mounted || token != _echoSessionToken) return;

        if (_isEchoPauseEnabled) {
          final elapsed = DateTime.now().difference(startedAt);
          final pauseDur = HifzWorkshopEngine.echoPauseDuration(elapsed);
          await _runEchoCountdown(pauseDur, token);
          if (!mounted || token != _echoSessionToken) return;
        }
      }

      if (_echoVerseIndex < _verses.length - 1) {
        setState(() => _echoVerseIndex++);
      } else {
        break;
      }
    }

    if (mounted && token == _echoSessionToken) {
      setState(() {
        _isEchoRunning = false;
        _isWaitingEcho = false;
        _echoProgress = 0.0;
      });
    }
  }

  Future<void> _runEchoCountdown(Duration pauseDuration, int token) async {
    final completer = Completer<void>();
    final totalMs = pauseDuration.inMilliseconds;
    var elapsedMs = 0;
    setState(() {
      _isWaitingEcho = true;
      _echoProgress = 1.0;
    });
    _echoCountdownTimer?.cancel();
    _echoCountdownTimer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted || token != _echoSessionToken) {
        t.cancel();
        if (!completer.isCompleted) completer.complete();
        return;
      }
      elapsedMs += 100;
      setState(() => _echoProgress = (1.0 - (elapsedMs / totalMs)).clamp(0.0, 1.0));
      if (elapsedMs >= totalMs) {
        t.cancel();
        if (!completer.isCompleted) completer.complete();
      }
    });
    return completer.future;
  }

  Future<void> _playCurrentChain() async {
    if (_isPlayingChain) {
      _stopAllPlayback();
      return;
    }
    if (_chainSteps.isEmpty) return;
    final allWithUlama = [..._verses, if (_nextPageFirstVerse != null) _nextPageFirstVerse!];
    final step = _chainSteps[_chainStepIndex];
    final token = ++_chainToken;
    setState(() => _isPlayingChain = true);
    for (final idx in step.verseIndices) {
      if (!mounted || token != _chainToken) return;
      if (idx < 0 || idx >= allWithUlama.length) continue;
      final v = allWithUlama[idx];
      await _audioController.playVerseAudioAndWait(
        v.sureId,
        v.ayetId,
        pageNumber: idx >= _verses.length ? widget.pageNumber + 1 : widget.pageNumber,
      );
    }
    if (mounted && token == _chainToken) setState(() => _isPlayingChain = false);
  }

  Future<void> _submitRating(HifzReviewGrade grade) async {
    await ref.read(ezberNotifierProvider).submitFsrsReview(
          pageId: widget.pageNumber,
          surahId: _verses.isNotEmpty ? _verses.first.sureId : null,
          grade: grade,
          mistakeAyahs: _mistakeAyahs.toList(),
        );
    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildActiveStage(
    String arabicFont,
    Color cardBg,
    Color borderStroke,
    Color primaryText,
    Color secondaryText,
    Color accent,
    List<QuranAyatModel> allWithUlama,
  ) {
    return switch (_stage) {
      HifzWorkshopStage.mealAsinalik => HifzWorkshopMealStageView(
          verses: _verses,
          mealMap: _mealMap,
          arabicFont: arabicFont,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryText: primaryText,
          secondaryText: secondaryText,
          accent: accent,
          onPlayVerse: (v) => _audioController.playVerseAudio(v.sureId, v.ayetId, pageNumber: widget.pageNumber),
          onProceedToEcho: () => _switchStage(HifzWorkshopStage.echoTaklit),
        ),
      HifzWorkshopStage.echoTaklit => HifzWorkshopEchoStageView(
          verse: _verses[_echoVerseIndex],
          mealText: _mealMap['${_verses[_echoVerseIndex].sureId}_${_verses[_echoVerseIndex].ayetId}'] ?? '',
          versePosition: _echoVerseIndex + 1,
          totalVerses: _verses.length,
          repeatTarget: _echoRepeatTarget,
          currentRepeat: _echoCurrentRepeat,
          playbackSpeed: _echoSpeed,
          isEchoEnabled: _isEchoPauseEnabled,
          isEchoRunning: _isEchoRunning,
          isWaitingEcho: _isWaitingEcho,
          echoProgress: _echoProgress,
          arabicFont: arabicFont,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryText: primaryText,
          secondaryText: secondaryText,
          accent: accent,
          onRepeatChanged: (r) => setState(() => _echoRepeatTarget = r),
          onToggleSpeed: () => setState(() => _echoSpeed = _echoSpeed == 1.0 ? 0.85 : 1.0),
          onToggleEchoPause: (v) => setState(() => _isEchoPauseEnabled = v),
          onTogglePlay: _toggleEchoLoop,
          onPreviousVerse: _echoVerseIndex > 0 ? () => setState(() => _echoVerseIndex--) : null,
          onNextVerse: _echoVerseIndex < _verses.length - 1 ? () => setState(() => _echoVerseIndex++) : null,
        ),
      HifzWorkshopStage.kumulatifZincir => HifzWorkshopChainStageView(
          step: _chainSteps[_chainStepIndex],
          allVersesWithUlama: allWithUlama,
          isPlayingChain: _isPlayingChain,
          arabicFont: arabicFont,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryText: primaryText,
          secondaryText: secondaryText,
          accent: accent,
          onPlayChain: _playCurrentChain,
          onPreviousStep: _chainStepIndex > 0 ? () => setState(() => _chainStepIndex--) : null,
          onNextStep: () {
            _stopAllPlayback();
            if (_chainStepIndex < _chainSteps.length - 1) {
              setState(() => _chainStepIndex++);
            } else {
              _switchStage(HifzWorkshopStage.kademeliPerde);
            }
          },
        ),
      HifzWorkshopStage.kademeliPerde => HifzWorkshopMaskView(
          verses: _verses,
          maskLevel: _maskLevel,
          revealedWordKeys: _revealedWordKeys,
          mistakeAyahs: _mistakeAyahs,
          arabicFont: arabicFont,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryText: primaryText,
          secondaryText: secondaryText,
          accent: accent,
          onMaskLevelChanged: (lvl) => setState(() {
            _maskLevel = lvl;
            _revealedWordKeys.clear();
          }),
          onRevealWord: (ayahId, key) => setState(() {
            _revealedWordKeys.add(key);
            _mistakeAyahs.add(ayahId);
          }),
          onResetMasks: () => setState(() => _revealedWordKeys.clear()),
          onPlayHintAudio: (v) => _audioController.playVerseAudio(v.sureId, v.ayetId, pageNumber: widget.pageNumber),
          onFinishAndRate: () {
            _stopAllPlayback();
            setState(() => _isRatingOverlayVisible = true);
          },
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final bg = isDark ? const Color(0xFF0F1714) : const Color(0xFFF5F8F6);
    final cardBg = isDark ? const Color(0xFF1A2621) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    final accent = isDark ? const Color(0xFF3EA388) : const Color(0xFF2D7D76);
    final borderStroke = isDark ? const Color(0xFF2C3E37) : const Color(0xFFDCE8E3);

    final surahName = SurahDataProvider.getSurahNameForPage(widget.pageNumber);
    final juzNo = SurahDataProvider.getJuzForPage(widget.pageNumber);
    final allWithUlama = [..._verses, if (_nextPageFirstVerse != null) _nextPageFirstVerse!];

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ezber Atölyesi · Sayfa ${widget.pageNumber}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryText)),
            Text('$surahName · $juzNo. Cüz', style: TextStyle(fontSize: 11.5, color: secondaryText)),
          ],
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: HifzWorkshopStage.values.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final st = HifzWorkshopStage.values[idx];
                    final active = st == _stage;
                    return ChoiceChip(
                      label: Text('${st.emoji} ${st.title}', style: const TextStyle(fontSize: 11.5)),
                      selected: active,
                      selectedColor: accent.withValues(alpha: 0.2),
                      labelStyle: TextStyle(fontWeight: FontWeight.bold, color: active ? accent : primaryText),
                      onSelected: (_) => _switchStage(st),
                    );
                  },
                ),
              ),
              Expanded(
                child: _isLoading
                    ? Center(child: CircularProgressIndicator(color: accent))
                    : _verses.isEmpty
                        ? Center(child: Text('Ayet bulunamadı', style: TextStyle(color: secondaryText)))
                        : _buildActiveStage(arabicFont, cardBg, borderStroke, primaryText, secondaryText, accent, allWithUlama),
              ),
            ],
          ),
          if (_isRatingOverlayVisible) _buildRatingOverlay(cardBg, primaryText, secondaryText),
        ],
      ),
    );
  }

  Widget _buildRatingOverlay(Color cardBg, Color primaryText, Color secondaryText) {
    final total = _verses.isEmpty ? 1 : _verses.length;
    final cleanVerses = (total - _mistakeAyahs.length).clamp(0, total);
    final score = ((cleanVerses / total) * 100).round();
    final pageStatus = ref.read(hifzDailyQueueProvider).valueOrNull?.statusesByPage[widget.pageNumber];
    return TalimFsrsRatingOverlay(
      pageNumber: widget.pageNumber,
      hasObjectiveScore: true,
      objectiveScore: score,
      currentStage: pageStatus?.stage ?? HifzStage.ham,
      currentFsrs: pageStatus?.fsrs ?? HifzFsrsState(pageId: widget.pageNumber),
      cardBg: cardBg,
      primaryTextColor: primaryText,
      secondaryTextColor: secondaryText,
      onSelectGrade: _submitRating,
      onExitWithoutSaving: () => Navigator.of(context).pop(),
    );
  }
}
