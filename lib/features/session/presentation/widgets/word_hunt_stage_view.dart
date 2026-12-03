import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/game_celebration_overlay.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../core/widgets/tension_vignette_overlay.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/widgets/letter_matrix_board.dart';
import '../../../puzzle/presentation/widgets/meaning_banner.dart';
import '../../../puzzle/presentation/widgets/word_preview_pill.dart';
import '../../state/session_controller.dart';
import '../../state/session_state.dart';
import 'bonus_word_jar_pill.dart';
import 'hunt_hud_widgets.dart';
import 'session_arena_backdrop.dart';
import 'session_word_tray.dart';

class WordHuntStageView extends ConsumerStatefulWidget {
  const WordHuntStageView({
    super.key,
    required this.state,
    required this.controller,
    required this.onExitRequested,
  });

  final MultiQuoteSessionState state;
  final SessionController controller;
  final VoidCallback onExitRequested;

  @override
  ConsumerState<WordHuntStageView> createState() => _WordHuntStageViewState();
}

class _WordHuntStageViewState extends ConsumerState<WordHuntStageView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popAnim;
  FloatingScorePop? _activePop;
  Timer? _popHideTimer;

  @override
  void initState() {
    super.initState();
    _popAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didUpdateWidget(covariant WordHuntStageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.state.floatingPop;
    if (incoming != null &&
        incoming.nonce != oldWidget.state.floatingPop?.nonce) {
      setState(() => _activePop = incoming);
      _popAnim.forward(from: 0);
      _popHideTimer?.cancel();
      _popHideTimer = Timer(const Duration(milliseconds: 1100), () {
        if (mounted) setState(() => _activePop = null);
      });
    }
  }

  @override
  void dispose() {
    _popHideTimer?.cancel();
    _popAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final progress =
        ref.watch(progressControllerProvider.select((st) => st.progress));
    final progressCtrl = ref.read(progressControllerProvider.notifier);

    final isUrgent =
        !s.isUnlimitedTime && s.remainingSeconds <= 15 && !s.isTimerPaused;
    final isComboHot = s.comboCount >= 2 && s.comboSecondsLeft > 0;

    return SessionArenaBackdrop(
      isComboHot: isComboHot,
      isUrgent: isUrgent,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                  child: HuntHudBar(
                    packTitle: s.session.pack.title,
                    comboCount: s.comboCount,
                    comboSecondsLeft: s.comboSecondsLeft,
                    foundCount: s.foundWords.length,
                    totalCount: math.max(1, s.session.targetWordCount),
                    remainingSeconds: s.remainingSeconds,
                    isUrgent: isUrgent,
                    isPaused: s.isTimerPaused,
                    isUnlimitedTime: s.isUnlimitedTime,
                    onTogglePause: widget.controller.togglePause,
                    onExit: widget.onExitRequested,
                  ),
                ),
                _SpotlightClueRow(
                  state: s,
                  savedWords: progress.savedWords,
                  autoMeaningEcho: progress.autoMeaningEcho,
                  onPrev: () => widget.controller.cycleSpotlightWord(-1),
                  onNext: () => widget.controller.cycleSpotlightWord(1),
                  onToggleSave: progressCtrl.toggleSavedWord,
                  onSpeakClue: s.spotlightWord == null
                      ? null
                      : () => widget.controller
                          .speakMeaning(s.spotlightWord!.word),
                  onSpeakEcho: s.meaningEcho == null
                      ? null
                      : () =>
                          widget.controller.speakWord(s.meaningEcho!.wordKey),
                ),
                _PreviewAndPopRow(
                  state: s,
                  bonusJarCount: progress.bonusJarCount,
                  activePop: _activePop,
                  popAnim: _popAnim,
                ),
                Expanded(
                  child: _BoardArea(
                    state: s,
                    hapticsEnabled: progress.hapticsEnabled,
                    isComboHot: isComboHot,
                    controller: widget.controller,
                  ),
                ),
                SessionWordTray(
                  words: s.session.boardLevel.words,
                  foundWords: s.foundWords,
                  hintedCells: s.hintedCells,
                  spotlightWordKey: s.spotlightWordKey,
                  isUrgent: isUrgent,
                  onSelectWord: widget.controller.selectSpotlightWord,
                ),
                HuntActionDock(
                  quoteCount: s.session.quotes.length,
                  isUnlimitedTime: s.isUnlimitedTime,
                  onHint: widget.controller.useHintJoker,
                  onTimeBoost: widget.controller.useTimeBoostJoker,
                  onFinishEarly: widget.controller.finishWordHuntEarly,
                ),
              ],
            ),
            Positioned.fill(
              child: TensionVignetteOverlay(
                isUrgent: isUrgent,
                isCritical: !s.isUnlimitedTime &&
                    s.remainingSeconds <= 8 &&
                    !s.isTimerPaused,
              ),
            ),
            Positioned.fill(
              child: GameCelebrationOverlay(burstNonce: s.celebrationNonce),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightClueRow extends StatelessWidget {
  const _SpotlightClueRow({
    required this.state,
    required this.savedWords,
    required this.autoMeaningEcho,
    required this.onPrev,
    required this.onNext,
    required this.onToggleSave,
    this.onSpeakClue,
    this.onSpeakEcho,
  });

  final MultiQuoteSessionState state;
  final Set<String> savedWords;
  final bool autoMeaningEcho;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final void Function(String key) onToggleSave;
  final VoidCallback? onSpeakClue;
  final VoidCallback? onSpeakEcho;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: Colors.white,
            ),
            tooltip: 'Önceki ipucu',
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: MeaningBanner(
              darkArena: true,
              selectedWord: state.spotlightWord,
              isSolved: state.spotlightWord != null &&
                  state.foundWords.contains(state.spotlightWord!.word),
              comboCount: state.comboCount,
              meaningEcho: autoMeaningEcho ? state.meaningEcho : null,
              savedWords: savedWords,
              onToggleSave: onToggleSave,
              onSpeakClue: onSpeakClue,
              onSpeakEcho: onSpeakEcho,
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white,
            ),
            tooltip: 'Sonraki ipucu',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _PreviewAndPopRow extends StatelessWidget {
  const _PreviewAndPopRow({
    required this.state,
    required this.bonusJarCount,
    required this.activePop,
    required this.popAnim,
  });

  final MultiQuoteSessionState state;
  final int bonusJarCount;
  final FloatingScorePop? activePop;
  final AnimationController popAnim;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: BonusWordJarPill(
                progressJarCount: bonusJarCount,
                sessionBonusCount: state.bonusWords.length,
              ),
            ),
            WordPreviewPill(
              darkArena: true,
              activeWord: state.activePathWord,
              feedback: state.feedback,
              invalidShakeNonce: state.invalidShakeNonce,
            ),
            if (activePop != null)
              FadeTransition(
                opacity: ReverseAnimation(popAnim),
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.25),
                    end: const Offset(0, -0.55),
                  ).animate(popAnim),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: activePop!.isBonus
                            ? const [Color(0xFFE7A84E), Color(0xFFD96C2C)]
                            : const [Color(0xFF3E8E7E), Color(0xFF274C56)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border:
                          Border.all(color: const Color(0xFFF6E2B3), width: 1.2),
                    ),
                    child: Text(
                      activePop!.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BoardArea extends StatelessWidget {
  const _BoardArea({
    required this.state,
    required this.hapticsEnabled,
    required this.isComboHot,
    required this.controller,
  });

  final MultiQuoteSessionState state;
  final bool hapticsEnabled;
  final bool isComboHot;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: LetterMatrixBoard(
            level: state.session.boardLevel,
            foundWords: state.foundWords,
            hintedCells: state.hintedCells,
            activePath: state.activePath,
            hapticsEnabled: hapticsEnabled,
            isComboHot: isComboHot,
            onPathChanged: controller.updateActivePath,
            onPathCommitted: controller.commitPath,
          ),
        ),
        if (state.isTimerPaused)
          Positioned.fill(
            child: Container(
              color: const Color(0xFF162E35).withValues(alpha: 0.90),
              alignment: Alignment.center,
              child: TactileGameButton(
                color: const Color(0xFF3E8E7E),
                icon: Icons.play_arrow_rounded,
                label: 'Oturuma Devam Et',
                onPressed: controller.togglePause,
              ),
            ),
          ),
      ],
    );
  }
}
