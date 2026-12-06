import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/session_controller.dart';
import '../../state/session_state.dart';
import '../widgets/quote_guess_stage_view.dart';
import '../widgets/session_summary_view.dart';
import '../widgets/timeout_choice_view.dart';
import '../widgets/word_hunt_stage_view.dart';

class SessionScreen extends ConsumerWidget {
  const SessionScreen({
    super.key,
    required this.packId,
    this.quoteCount = 4,
    this.anchorQuoteId,
    this.sessionKey,
    this.runnerBonusSeconds = 0,
  });

  final String packId;
  final int quoteCount;
  final int? anchorQuoteId;
  final String? sessionKey;
  final int runnerBonusSeconds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = SessionLaunchArgs(
      packId: packId,
      quoteCount: quoteCount,
      anchorQuoteId: anchorQuoteId,
      sessionKey: sessionKey,
      runnerBonusSeconds: runnerBonusSeconds,
    );
    final state = ref.watch(sessionControllerProvider(args));
    final controller = ref.read(sessionControllerProvider(args).notifier);

    return PopScope(
      canPop: state.phase == SessionPhase.summary,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldExit = await _confirmExit(context, state.phase);
        if (shouldExit && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF162E35),
        body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: switch (state.phase) {
              SessionPhase.wordHunt => WordHuntStageView(
                  key: const ValueKey('phase_hunt'),
                  state: state,
                  controller: controller,
                  onExitRequested: () async {
                    final ok = await _confirmExit(context, state.phase);
                    if (ok && context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              SessionPhase.timeOutChoice => TimeoutChoiceView(
                  key: const ValueKey('phase_timeout'),
                  state: state,
                  controller: controller,
                ),
              SessionPhase.quoteGuess => QuoteGuessStageView(
                  key: const ValueKey('phase_guess'),
                  state: state,
                  controller: controller,
                  onExitRequested: () async {
                    final ok = await _confirmExit(context, state.phase);
                    if (ok && context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              SessionPhase.summary => SessionSummaryView(
                  key: const ValueKey('phase_summary'),
                  state: state,
                  onNewSession: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => SessionScreen(
                          packId: packId,
                          quoteCount: quoteCount,
                        ),
                      ),
                    );
                  },
                  onReturnLobby: () => Navigator.of(context).pop(),
                ),
            },
          ),
      ),
    );
  }

  Future<bool> _confirmExit(BuildContext context, SessionPhase phase) async {
    if (phase == SessionPhase.summary) return true;
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Oturumdan çıkılsın mı?'),
        content: const Text(
          'Mevcut oturumdaki ilerlemen kaydedilmeden lobiye dönülecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Devam Et'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Çık'),
          ),
        ],
      ),
    );
    return res ?? false;
  }
}
