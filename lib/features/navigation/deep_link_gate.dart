import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/core_providers.dart';
import '../daily_challenge/domain/challenge_invite.dart';
import '../daily_challenge/domain/duel_models.dart';
import '../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../daily_challenge/presentation/screens/live_duel_screen.dart';
import '../progress/state/progress_controller.dart';

class DeepLinkGate extends ConsumerStatefulWidget {
  const DeepLinkGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DeepLinkGate> createState() => _DeepLinkGateState();
}

class _DeepLinkGateState extends ConsumerState<DeepLinkGate> {
  StreamSubscription<String>? _sub;
  String? _lastHandledCode;
  DateTime? _lastHandledAt;

  @override
  void initState() {
    super.initState();
    final deepLinks = ref.read(deepLinkServiceProvider);
    _sub = deepLinks.links.listen(_handleRawLink);
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePendingAndInitial());
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  Future<void> _consumePendingAndInitial() async {
    if (!mounted) return;
    final pending = ref.read(pendingChallengeInviteProvider);
    if (pending != null) {
      ref.read(pendingChallengeInviteProvider.notifier).state = null;
      await _openInvite(pending);
      return;
    }
    final initial = await ref.read(deepLinkServiceProvider).getInitialLink();
    if (initial != null && mounted) {
      await _handleRawLink(initial);
    }
  }

  Future<void> _handleRawLink(String raw) async {
    final duelCode = DuelRoomLink.tryParse(raw);
    final invite = duelCode != null
        ? ChallengeInvite(dateKey: '', duelRoomCode: duelCode)
        : ChallengeInvite.tryParse(raw);
    if (invite == null || !mounted) return;

    final hasSeenOnboarding =
        ref.read(progressControllerProvider).progress.hasSeenOnboarding;
    if (!hasSeenOnboarding) {
      ref.read(pendingChallengeInviteProvider.notifier).state = invite;
      return;
    }

    await _openInvite(invite);
  }

  Future<void> _openInvite(ChallengeInvite invite) async {
    final code = invite.duelRoomCode ?? invite.toShortCode();
    final now = DateTime.now();
    if (_lastHandledCode == code &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!) < const Duration(seconds: 3)) {
      return;
    }
    _lastHandledCode = code;
    _lastHandledAt = now;

    try {
      await ref.read(bootstrapProvider.future);
    } catch (_) {
      return;
    }
    if (!mounted) return;

    final nav = Navigator.maybeOf(context);
    if (nav == null) return;
    final route = invite.duelRoomCode != null
        ? MaterialPageRoute<void>(
            builder: (_) => LiveDuelScreen.join(roomCode: invite.duelRoomCode!),
          )
        : MaterialPageRoute<void>(
            builder: (_) => DailyChallengeScreen(invite: invite),
          );
    unawaited(nav.push(route));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      progressControllerProvider.select((s) => s.progress.hasSeenOnboarding),
      (prev, next) {
        if (next && prev != true) {
          unawaited(_consumePendingAndInitial());
        }
      },
    );
    return widget.child;
  }
}
