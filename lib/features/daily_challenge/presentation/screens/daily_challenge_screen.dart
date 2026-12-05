import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/session_audio_controls.dart';
import '../../domain/challenge_invite.dart';
import '../../domain/duel_models.dart';
import '../../state/daily_challenge_controller.dart';
import '../../state/daily_challenge_state.dart';
import '../widgets/alphabet_wheel_widget.dart';
import '../widgets/daily_challenge_summary_view.dart';
import '../widgets/live_opponent_banner.dart';

class DailyChallengeScreen extends ConsumerWidget {
  const DailyChallengeScreen({
    super.key,
    this.invite,
    this.liveDuelSnapshot,
    this.myPlayerId,
    this.onLiveProgressChanged,
  });

  final ChallengeInvite? invite;
  final DuelRoomSnapshot? liveDuelSnapshot;
  final String? myPlayerId;
  final void Function(DailyChallengeState)? onLiveProgressChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launchArgs = DailyChallengeLaunchArgs(invite: invite);
    final state = ref.watch(dailyChallengeControllerProvider(launchArgs));
    final controller =
        ref.read(dailyChallengeControllerProvider(launchArgs).notifier);

    if (onLiveProgressChanged != null) {
      ref.listen<DailyChallengeState>(
        dailyChallengeControllerProvider(launchArgs),
        (_, next) => onLiveProgressChanged!(next),
      );
    }

    return Scaffold(
      body: SafeArea(
        top: false,
        child: state.isFinished
            ? DailyChallengeSummaryView(
                state: state,
                invite: invite,
                liveDuelSnapshot: liveDuelSnapshot,
                myPlayerId: myPlayerId,
                onReplay: () {
                  ref.invalidate(dailyChallengeControllerProvider(launchArgs));
                },
                onDone: () => Navigator.of(context).pop(),
              )
            : _ActiveChallengeBody(
                state: state,
                controller: controller,
                invite: invite,
                liveDuelSnapshot: liveDuelSnapshot,
                myPlayerId: myPlayerId,
                onExit: () => Navigator.of(context).pop(),
              ),
      ),
    );
  }
}

class _ActiveChallengeBody extends StatelessWidget {
  const _ActiveChallengeBody({
    required this.state,
    required this.controller,
    required this.onExit,
    this.invite,
    this.liveDuelSnapshot,
    this.myPlayerId,
  });

  final DailyChallengeState state;
  final DailyChallengeController controller;
  final VoidCallback onExit;
  final ChallengeInvite? invite;
  final DuelRoomSnapshot? liveDuelSnapshot;
  final String? myPlayerId;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final options = state.activeQuestion.options;
    final secs = state.remainingSeconds.ceil();
    final targetNote = invite?.targetScore != null
        ? ' • Hedef: ${invite!.targetScore} P'
        : '';

    return Column(
      children: [
        CurvedArenaHeader(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 20),
          curveHeight: 16,
          seamOverlay: FloatingSeamPill(
            label: state.isNarratingClue
                ? '${state.activeIndex + 1} / 27  •  Dinle...'
                : '${state.activeIndex + 1} / 27  •  ${secs}s$targetNote',
            accentColor: !state.isNarratingClue && state.remainingSeconds <= 3.5
                ? palette.coral
                : palette.ink,
          ),
          child: _ChallengeTopBar(state: state, onExit: onExit),
        ),
        if (liveDuelSnapshot != null)
          LiveOpponentBanner(
            snapshot: liveDuelSnapshot!,
            myPlayerId: myPlayerId ?? '',
            myResolvedCount: state.resolvedCount,
            myScore: state.livePoints,
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: AlphabetWheelWidget(state: state),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.55,
            children: [
              for (final opt in options)
                _ChallengeOptionTile(
                  label: opt.display,
                  enabled: !state.isRevealing,
                  palette: palette,
                  onTap: () => controller.selectOption(opt),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: state.isRevealing ? null : controller.passQuestion,
              icon: const Icon(Icons.skip_next_rounded, size: 19),
              label: Text(
                state.lap >= 2 ? 'Pas / Kapat' : 'Pas Geç (2. Tura Bırak)',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChallengeOptionTile extends StatelessWidget {
  const _ChallengeOptionTile({
    required this.label,
    required this.enabled,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.inkOutline, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: palette.inkOutline.withValues(alpha: 0.75),
              offset: const Offset(0, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: palette.ink,
          ),
        ),
      ),
    );
  }
}

class _ChallengeTopBar extends StatelessWidget {
  const _ChallengeTopBar({required this.state, required this.onExit});

  final DailyChallengeState state;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        GameKeycapButton(
          onPressed: onExit,
          icon: Icons.arrow_back_rounded,
          tooltip: 'Meydan okumadan çık',
          size: 40,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '27 Harf, 27 Soru',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: palette.inkOutline,
                ),
              ),
              Text(
                'Oturum #${state.sessionNumber} • Günlük Çark',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: palette.inkOutline.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
        _CountChip(
          label: '+${state.livePoints} P',
          icon: Icons.stars_rounded,
          color: palette.warm,
        ),
        const SizedBox(width: 5),
        _CountChip(
          label: '${state.passedCount}',
          icon: Icons.refresh_rounded,
          color: palette.accent,
        ),
        const SizedBox(width: 5),
        const SessionAudioButton.keycap(size: 36),
      ],
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.inkOutline, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}
