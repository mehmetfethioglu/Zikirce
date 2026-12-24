import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../data/composite_hifz_stt_engine.dart';
import '../../data/hifz_arabic_stt_service.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../domain/hifz_phoneme_aligner.dart';
import '../../domain/hifz_recitation_matcher.dart';
import '../../domain/talim_audio_controller.dart';
import '../../providers/ezber_providers.dart';
import '../../providers/hifz_local_ai_providers.dart';
import '../widgets/hifz_digital_hoca_mushaf_view.dart';
import '../widgets/hifz_digital_hoca_parts.dart';
import '../widgets/hifz_digital_hoca_result_card.dart';
import '../widgets/hifz_local_model_manager_sheet.dart';

/// Dijital Hoca screen that evaluates Arabic recitation via live STT + Uthmani word matching.
class HifzDigitalHocaScreen extends ConsumerStatefulWidget {
  final int pageNumber;
  final ArabicSttEngine? sttEngineOverride;
  final List<QuranAyatModel>? initialVersesOverride;

  const HifzDigitalHocaScreen({
    super.key,
    required this.pageNumber,
    this.sttEngineOverride,
    this.initialVersesOverride,
  });

  @override
  ConsumerState<HifzDigitalHocaScreen> createState() => _HifzDigitalHocaScreenState();
}

class _HifzDigitalHocaScreenState extends ConsumerState<HifzDigitalHocaScreen> {
  late final ArabicSttEngine _sttEngine;
  late final bool _ownsSttEngine;
  final TalimAudioController _audioController = TalimAudioController();
  final AudioPlayer _selfPlayer = AudioPlayer();
  final TextEditingController _manualController = TextEditingController();
  StreamSubscription<ArabicSttEvent>? _sttSub;

  List<QuranAyatModel> _verses = const [];
  bool _loadingVerses = true;
  bool _isSttAvailable = false;
  bool _showManualBar = false;
  bool _isListening = false;
  bool _hideUnreadWords = true;
  bool _useMushafView = true;
  bool _isFinished = false;

  String _accumulatedTranscript = '';
  String _currentPartial = '';
  String _accumulatedPhonemes = '';
  String _currentPhonemePartial = '';
  bool _usesPhonemeMode = false;
  String? _statusMessage;
  HifzReviewGrade _selectedGrade = HifzReviewGrade.good;
  final Set<int> _peekedIndices = <int>{};

  @override
  void initState() {
    super.initState();
    _ownsSttEngine = widget.sttEngineOverride == null;
    _sttEngine = widget.sttEngineOverride ??
        CompositeHifzSttEngine(manager: ref.read(hifzLocalModelManagerProvider));
    _sttSub = _sttEngine.events.listen(_handleSttEvent);
    _initPageAndStt();
  }

  Future<void> _initPageAndStt() async {
    try {
      final verses = widget.initialVersesOverride ??
          (await QuranPageRepository.getPage(widget.pageNumber)).quranAyats;
      final available = await _sttEngine.isAvailable();
      if (!mounted) return;
      setState(() {
        _verses = verses;
        _isSttAvailable = available;
        _showManualBar = !available;
        _loadingVerses = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingVerses = false;
        _statusMessage = 'Sayfa yüklenemedi: $e';
      });
    }
  }

  void _handleSttEvent(ArabicSttEvent event) {
    if (!mounted) return;
    switch (event.type) {
      case ArabicSttEventType.partial:
        setState(() {
          if (event.phonemes != null) {
            _usesPhonemeMode = true;
            _currentPhonemePartial = event.phonemes!;
          } else {
            _usesPhonemeMode = false;
            _currentPartial = event.text;
          }
          _isFinished = false;
        });
      case ArabicSttEventType.finalResult:
        setState(() {
          if (event.phonemes != null) {
            _usesPhonemeMode = true;
            final p = event.phonemes!.trim();
            if (p.isNotEmpty) {
              _accumulatedPhonemes = '$_accumulatedPhonemes$p';
            }
            _currentPhonemePartial = '';
          } else if (event.text.trim().isNotEmpty) {
            _usesPhonemeMode = false;
            _accumulatedTranscript = _accumulatedTranscript.isEmpty
                ? event.text.trim()
                : '$_accumulatedTranscript ${event.text.trim()}';
            _currentPartial = '';
          }
          _isListening = false;
        });
      case ArabicSttEventType.status:
        if (event.text == 'listening') {
          setState(() {
            _isListening = true;
            _statusMessage = 'Arapça tilavetiniz dinleniyor...';
          });
        } else if (event.text == 'ended') {
          setState(() => _isListening = false);
        }
      case ArabicSttEventType.error:
        setState(() {
          _isListening = false;
          _statusMessage = event.text;
          if (event.errorCode == 'unavailable') _showManualBar = true;
        });
      case ArabicSttEventType.rms:
        break;
    }
  }

  String get _combinedTranscript {
    if (_currentPartial.trim().isEmpty) return _accumulatedTranscript;
    if (_accumulatedTranscript.trim().isEmpty) return _currentPartial;
    return '$_accumulatedTranscript $_currentPartial';
  }

  String get _combinedPhonemes => '$_accumulatedPhonemes$_currentPhonemePartial';

  HifzRecitationReport _evaluateReport({required bool isFinal}) {
    if (_usesPhonemeMode) {
      return HifzPhonemeAligner.evaluatePhonemes(
        verses: _verses,
        phonemeStream: _combinedPhonemes,
        isFinalEvaluation: isFinal,
      );
    }
    return HifzRecitationMatcher.evaluate(
      verses: _verses,
      transcript: _combinedTranscript,
      isFinalEvaluation: isFinal,
    );
  }

  Future<void> _playUserSelfRecording() async {
    final engine = _sttEngine;
    if (engine is! HifzRichRecitationEngine) return;
    final wavPath = await (engine as HifzRichRecitationEngine).exportLastUserAudioWav();
    if (wavPath == null || !mounted) return;
    try {
      await _selfPlayer.setFilePath(wavPath);
      await _selfPlayer.play();
    } catch (e) {
      debugPrint('[HifzDigitalHocaScreen] self playback error: $e');
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _sttEngine.stopListening();
      if (mounted) setState(() => _isListening = false);
      return;
    }
    setState(() {
      _isFinished = false;
      _statusMessage = 'Dinleme başlatılıyor...';
    });
    final ok = await _sttEngine.startListening(locale: 'ar-SA');
    if (mounted) {
      setState(() {
        _isListening = ok;
        if (!ok && _statusMessage == 'Dinleme başlatılıyor...') {
          _statusMessage = 'Mikrofon / ses tanıma başlatılamadı.';
          _showManualBar = true;
        }
      });
    }
  }

  Future<void> _finishEvaluation() async {
    if (_isListening) {
      await _sttEngine.stopListening();
    }
    final report = _evaluateReport(isFinal: true);
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _isFinished = true;
      _selectedGrade = report.suggestedGrade;
    });
  }

  void _applyManualText() {
    final text = _manualController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _accumulatedTranscript = text;
      _currentPartial = '';
      _usesPhonemeMode = false;
      _isFinished = true;
    });
    final report = _evaluateReport(isFinal: true);
    setState(() => _selectedGrade = report.suggestedGrade);
  }

  void _resetSession() {
    if (_isListening) _sttEngine.cancel();
    _manualController.clear();
    setState(() {
      _isListening = false;
      _isFinished = false;
      _accumulatedTranscript = '';
      _currentPartial = '';
      _accumulatedPhonemes = '';
      _currentPhonemePartial = '';
      _usesPhonemeMode = false;
      _peekedIndices.clear();
      _statusMessage = null;
    });
  }

  Future<void> _saveFsrs(HifzRecitationReport report) async {
    final firstSurahId = _verses.isNotEmpty ? _verses.first.sureId : null;
    await ref.read(ezberNotifierProvider).submitFsrsReview(
          pageId: widget.pageNumber,
          surahId: firstSurahId,
          grade: _selectedGrade,
          mistakeAyahs: report.mistakeAyahs,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Sayfa ${widget.pageNumber} Dijital Hoca değerlendirmesi kaydedildi (${_selectedGrade.label}).',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _shareReport(HifzRecitationReport report) async {
    final pct = report.accuracyPercent.round();
    final mistakes = report.mistakeAyahs.isEmpty
        ? 'Yok'
        : 'Ayet ${report.mistakeAyahs.join(", ")}';
    final msg = '📖 Zikirce Dijital Hoca Arz Raporu\n'
        'Sayfa: ${widget.pageNumber} | İsabet: %$pct (${_selectedGrade.label})\n'
        'Takılınan Ayetler: $mistakes';
    try {
      await Share.share(msg, subject: 'Zikirce Dijital Hoca Raporu');
    } catch (_) {
      // Desktop / test environments may not have share sheet channel.
    }
  }

  @override
  void dispose() {
    _sttSub?.cancel();
    if (_ownsSttEngine) {
      _sttEngine.dispose();
    }
    _audioController.dispose();
    unawaited(_selfPlayer.dispose());
    _manualController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF121916) : const Color(0xFFF4F8F6);
    final cardBg = isDark ? const Color(0xFF1C2722) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    final borderStroke = isDark ? const Color(0xFF2C3C35) : const Color(0xFFDCE7E3);

    final report = _evaluateReport(isFinal: _isFinished);
    final hasRichAudio = _sttEngine is HifzRichRecitationEngine &&
        (_sttEngine as HifzRichRecitationEngine).isOfflineLocal;

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Dijital Hoca • Sayfa ${widget.pageNumber}',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: primaryText),
        ),
        actions: [
          IconButton(
            key: const Key('digital_hoca_model_mgr_btn'),
            tooltip: 'Yerel AI Motoru',
            icon: Icon(Icons.memory_rounded, color: secondaryText),
            onPressed: () =>
                HifzLocalModelManagerSheet.show(context, showQuickTestButton: false),
          ),
          IconButton(
            key: const Key('digital_hoca_view_toggle_btn'),
            tooltip: _useMushafView ? 'Kart Görünümü' : 'Mushaf Görünümü',
            icon: Icon(_useMushafView ? Icons.view_agenda_outlined : Icons.menu_book_rounded, color: secondaryText),
            onPressed: () => setState(() => _useMushafView = !_useMushafView),
          ),
          IconButton(
            tooltip: 'Manuel Metin Modu',
            icon: Icon(Icons.keyboard_alt_outlined, color: secondaryText),
            onPressed: () => setState(() => _showManualBar = !_showManualBar),
          ),
          IconButton(
            tooltip: 'Sıfırla',
            icon: Icon(Icons.refresh_rounded, color: secondaryText),
            onPressed: _resetSession,
          ),
        ],
      ),
      body: _loadingVerses
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                HifzDigitalHocaModeBar(
                  hideUnreadWords: _hideUnreadWords,
                  accuracyPercent: report.accuracyPercent.round(),
                  onModeChanged: (v) => setState(() => _hideUnreadWords = v),
                ),
                if (_statusMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(fontSize: 11.5, color: secondaryText),
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    children: [
                      if (_showManualBar)
                        HifzDigitalHocaFallbackBar(
                          controller: _manualController,
                          sttAvailable: _isSttAvailable,
                          onEvaluateText: _applyManualText,
                          cardBg: cardBg,
                          borderStroke: borderStroke,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                        ),
                      if (_isFinished) ...[
                        HifzDigitalHocaResultCard(
                          report: report,
                          selectedGrade: _selectedGrade,
                          onSelectGrade: (g) => setState(() => _selectedGrade = g),
                          onSaveFsrs: () => _saveFsrs(report),
                          onShareReport: () => _shareReport(report),
                          onPlayUserRecording: hasRichAudio ? _playUserSelfRecording : null,
                          cardBg: cardBg,
                          borderStroke: borderStroke,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_useMushafView)
                        HifzDigitalHocaMushafView(
                          pageNumber: widget.pageNumber,
                          verses: _verses,
                          report: report,
                          hideUnreadWords: _hideUnreadWords,
                          peekedIndices: _peekedIndices,
                          onPeekWord: (idx) => setState(() => _peekedIndices.add(idx)),
                          onPlayWordOrAyah: (surahId, ayahId, wordOrder) =>
                              _audioController.playVerseAudio(
                            surahId,
                            ayahId,
                            pageNumber: widget.pageNumber,
                          ),
                          isDark: isDark,
                        )
                      else
                        HifzDigitalHocaWordFlow(
                          verses: _verses,
                          report: report,
                          hideUnreadWords: _hideUnreadWords,
                          peekedIndices: _peekedIndices,
                          onPeekWord: (idx) => setState(() => _peekedIndices.add(idx)),
                          onPlayAyahAudio: (surahId, ayahId) => _audioController.playVerseAudio(
                            surahId,
                            ayahId,
                            pageNumber: widget.pageNumber,
                          ),
                          isDark: isDark,
                          cardBg: cardBg,
                          borderStroke: borderStroke,
                          primaryText: primaryText,
                        ),
                    ],
                  ),
                ),
                HifzDigitalHocaBottomBar(
                  isListening: _isListening,
                  onToggleMic: _toggleMic,
                  onFinishEvaluation: _finishEvaluation,
                  cardBg: cardBg,
                  borderStroke: borderStroke,
                ),
              ],
            ),
    );
  }
}
