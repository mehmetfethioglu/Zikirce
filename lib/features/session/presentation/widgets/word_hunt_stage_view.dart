import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_celebration_overlay.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tension_vignette_overlay.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/widgets/letter_matrix_board.dart';
import '../../../puzzle/presentation/widgets/meaning_banner.dart';
import '../../../puzzle/presentation/widgets/word_preview_pill.dart';
import '../../state/session_controller.dart';
import '../../state/session_state.dart';
import 'hunt_hud_widgets.dart';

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
    final palette = context.palette;
    final s = widget.state;
    final progress =
        ref.watch(progressControllerProvider.select((st) => st.progress));
    final progressCtrl = ref.read(progressControllerProvider.notifier);

    final mins = (s.remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (s.remainingSeconds % 60).toString().padLeft(2, '0');
    final isUrgent = s.remainingSeconds <= 15;

    return Stack(
      children: [
        Column(
          children: [
            CurvedArenaHeader(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              curveHeight: 18,
              seamOverlay: FloatingSeamPill(
                label: '$mins:$secs',
                accentColor: isUrgent ? palette.coral : palette.ink,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HuntHudBar(
                    packTitle: s.session.pack.title,
                    comboCount: s.comboCount,
                    comboSecondsLeft: s.comboSecondsLeft,
                    foundCount: s.foundWords.length,
                    totalCount: math.max(1, s.session.targetWordCount),
                    isPaused: s.isTimerPaused,
                    onTogglePause: widget.controller.togglePause,
                    onExit: widget.onExitRequested,
                  ),
                  const SizedBox(height: 6),
                  _SpotlightClueRow(
                    state: s,
                    savedWords: progress.savedWords,
                    autoMeaningEcho: progress.autoMeaningEcho,
                    onPrev: () => widget.controller.cycleSpotlightWord(-1),
                    onNext: () => widget.controller.cycleSpotlightWord(1),
                    onToggleSave: progressCtrl.toggleSavedWord,
                  ),
                ],
              ),
            ),
            _PreviewAndPopRow(state: s, activePop: _activePop, popAnim: _popAnim),
            Expanded(
              child: _BoardArea(
                state: s,
                hapticsEnabled: progress.hapticsEnabled,
                controller: widget.controller,
              ),
            ),
            HuntActionDock(
              quoteCount: s.session.quotes.length,
              onHint: widget.controller.useHintJoker,
              onTimeBoost: widget.controller.useTimeBoostJoker,
              onFinishEarly: widget.controller.finishWordHuntEarly,
            ),
          ],
        ),
        Positioned.fill(
          child: TensionVignetteOverlay(
            isUrgent: s.remainingSeconds <= 15 && !s.isTimerPaused,
            isCritical: s.remainingSeconds <= 8 && !s.isTimerPaused,
          ),
        ),
        Positioned.fill(
          child: GameCelebrationOverlay(burstNonce: s.celebrationNonce),
        ),
      ],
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
  });

  final MultiQuoteSessionState state;
  final Set<String> savedWords;
  final bool autoMeaningEcho;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final void Function(String key) onToggleSave;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: Icon(Icons.chevron_left_rounded, color: palette.inkOutline),
            tooltip: 'Önceki ipucu',
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: MeaningBanner(
              selectedWord: state.spotlightWord,
              isSolved: state.spotlightWord != null &&
                  state.foundWords.contains(state.spotlightWord!.word),
              comboCount: state.comboCount,
              meaningEcho: autoMeaningEcho ? state.meaningEcho : null,
              savedWords: savedWords,
              onToggleSave: onToggleSave,
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: Icon(Icons.chevron_right_rounded, color: palette.inkOutline),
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
    required this.activePop,
    required this.popAnim,
  });

  final MultiQuoteSessionState state;
  final FloatingScorePop? activePop;
  final AnimationController popAnim;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: 36,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            WordPreviewPill(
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
                      color: activePop!.isBonus ? palette.warm : palette.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      activePop!.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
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
    required this.controller,
  });

  final MultiQuoteSessionState state;
  final bool hapticsEnabled;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: LetterMatrixBoard(
            level: state.session.boardLevel,
            foundWords: state.foundWords,
            hintedCells: state.hintedCells,
            activePath: state.activePath,
            hapticsEnabled: hapticsEnabled,
            isComboHot: state.comboCount >= 2 && state.comboSecondsLeft > 0,
            onPathChanged: controller.updateActivePath,
            onPathCommitted: controller.commitPath,
          ),
        ),
        if (state.isTimerPaused)
          Positioned.fill(
            child: Container(
              color: palette.canvas.withValues(alpha: 0.9),
              alignment: Alignment.center,
              child: FilledButton.icon(
                onPressed: controller.togglePause,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Oturuma Devam Et'),
              ),
            ),
          ),
      ],
    );
  }
}
