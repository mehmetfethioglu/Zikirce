import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_keycaps.dart';
import '../../domain/challenge_invite.dart';
import '../../domain/duel_models.dart';
import '../../state/daily_challenge_state.dart';
import '../widgets/duel_waiting_views.dart';
import 'daily_challenge_screen.dart';

/// Real-time 1v1 Duel coordinator:
/// 1) 1-minute Waiting Room (host shares 1-tap link -> opponent opens directly)
/// 2) Synchronized 3-2-1 countdown when both players are ready
/// 3) Launches identical-seed [DailyChallengeScreen] with live opponent HUD.
class LiveDuelScreen extends ConsumerStatefulWidget {
  const LiveDuelScreen.host({
    super.key,
    this.autoShare = false,
  }) : roomCode = null;

  const LiveDuelScreen.join({
    super.key,
    required String this.roomCode,
  }) : autoShare = false;

  final String? roomCode;
  final bool autoShare;

  @override
  ConsumerState<LiveDuelScreen> createState() => _LiveDuelScreenState();
}

class _LiveDuelScreenState extends ConsumerState<LiveDuelScreen> {
  DuelRoomSnapshot? _room;
  String? _error;
  bool _loading = true;
  bool _copied = false;
  bool _countdownElapsed = false;
  bool _waitExpired = false;
  bool _didAutoShare = false;
  bool _forceCreateHost = false;

  StreamSubscription<DuelRoomSnapshot>? _sub;
  Timer? _countdownTimer;
  Timer? _waitTimer;
  final Stopwatch _countdownWatch = Stopwatch();
  int _countdownInitialMs = 0;
  int _waitSecondsLeft = 60;

  String _lastSentSignature = '';

  @override
  void initState() {
    super.initState();
    unawaited(_initRoom());
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    _countdownTimer?.cancel();
    _waitTimer?.cancel();
    _countdownWatch.stop();
    super.dispose();
  }

  Future<void> _initRoom() async {
    final service = ref.read(duelRoomServiceProvider);
    final nickname = ref.read(playerNicknameProvider);
    try {
      final isHostMode = widget.roomCode == null || _forceCreateHost;
      final snap = isHostMode
          ? await service.createRoom(nickname: nickname)
          : await service.joinRoom(widget.roomCode!, nickname: nickname);
      if (!mounted) return;
      _applySnapshot(snap);
      await _sub?.cancel();
      _sub = service.watchRoom(snap.roomCode).listen(
        (next) {
          if (mounted) _applySnapshot(next);
        },
        onError: (_) {},
      );
    } on Exception catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  void _resetAndCreateFreshRoom() {
    unawaited(_sub?.cancel());
    _waitTimer?.cancel();
    _waitTimer = null;
    _countdownTimer?.cancel();
    _countdownWatch..stop()..reset();
    setState(() {
      _loading = true;
      _error = null;
      _copied = false;
      _waitExpired = false;
      _waitSecondsLeft = 60;
      _countdownElapsed = false;
      _didAutoShare = false;
      _forceCreateHost = true;
      _room = null;
    });
    unawaited(_initRoom());
  }

  void _applySnapshot(DuelRoomSnapshot next) {
    if (next.status == DuelRoomStatus.expired) {
      _waitExpired = true;
      _waitSecondsLeft = 0;
      _waitTimer?.cancel();
      _waitTimer = null;
      unawaited(_sub?.cancel());
    } else if (next.status == DuelRoomStatus.waiting && !_waitExpired) {
      final serverSeconds = ((next.initialWaitRemainingMs + 999) ~/ 1000).clamp(0, 60);
      if (_waitTimer == null) {
        _waitSecondsLeft = serverSeconds;
        if (_waitSecondsLeft <= 0) {
          _waitExpired = true;
        } else {
          _waitTimer = Timer.periodic(const Duration(seconds: 1), (_) {
            if (!mounted) return;
            if (_waitSecondsLeft <= 1) {
              _waitTimer?.cancel();
              _waitTimer = null;
              unawaited(_sub?.cancel());
              setState(() {
                _waitSecondsLeft = 0;
                _waitExpired = true;
              });
            } else {
              setState(() => _waitSecondsLeft -= 1);
            }
          });
        }
      } else if (serverSeconds < _waitSecondsLeft) {
        _waitSecondsLeft = serverSeconds;
      }
      if (widget.autoShare && !_didAutoShare && !_waitExpired) {
        _didAutoShare = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_shareLink(next));
        });
      }
    } else if (next.status == DuelRoomStatus.countdown &&
        !_countdownWatch.isRunning &&
        !_countdownElapsed) {
      _waitTimer?.cancel();
      _waitTimer = null;
      _waitExpired = false;
      _countdownInitialMs = next.initialCountdownRemainingMs;
      if (_countdownInitialMs <= 0) {
        _countdownElapsed = true;
      } else {
        _countdownWatch..reset()..start();
        _countdownTimer?.cancel();
        _countdownTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
          if (!mounted) return;
          if (_countdownWatch.elapsedMilliseconds >= _countdownInitialMs) {
            _countdownTimer?.cancel();
            _countdownWatch.stop();
            setState(() => _countdownElapsed = true);
          } else {
            setState(() {});
          }
        });
      }
    } else if (next.status == DuelRoomStatus.playing ||
        next.status == DuelRoomStatus.finished) {
      _waitTimer?.cancel();
      _waitTimer = null;
      _countdownElapsed = true;
      _countdownTimer?.cancel();
      _countdownWatch.stop();
    }

    setState(() {
      _loading = false;
      _error = null;
      _room = next;
    });
  }

  int get _remainingWaitSeconds => _waitExpired ? 0 : _waitSecondsLeft;

  int get _remainingCountdownSeconds {
    final remMs = (_countdownInitialMs - _countdownWatch.elapsedMilliseconds).clamp(0, 10000);
    return ((remMs + 999) ~/ 1000).clamp(1, 5);
  }

  void _onChallengeProgressChanged(DailyChallengeState st) {
    final room = _room;
    if (room == null) return;
    final letter = st.isFinished ? 'Z' : st.activeQuestion.letter;
    final score = st.isFinished ? st.earnedPoints : st.livePoints;
    final sig = '${st.activeIndex}:$letter:${st.resolvedCount}:${st.correctCount}:$score:${st.isFinished}';
    if (sig == _lastSentSignature) return;
    _lastSentSignature = sig;

    unawaited(
      ref.read(duelRoomServiceProvider).sendProgress(
            roomCode: room.roomCode,
            activeIndex: st.activeIndex,
            letter: letter,
            resolvedCount: st.resolvedCount,
            correctCount: st.correctCount,
            score: score,
            isFinished: st.isFinished,
          ),
    );
  }

  Future<void> _shareLink(DuelRoomSnapshot room) async {
    final msg = '⚔️ Cühela — Canlı 1v1 Kelime Düellosu\n'
        'Oda Kodu: ${room.roomCode}\n'
        '⏳ Bu davet 1 dakika geçerlidir. Tıkladığında 3-2-1 sayımıyla aynı anda başlayacağız!\n\n'
        'Katıl: ${room.shareUrl()}';
    await SharePlus.instance.share(ShareParams(text: msg));
  }

  Future<void> _copyLink(DuelRoomSnapshot room) async {
    setState(() => _copied = true);
    try {
      await Clipboard.setData(ClipboardData(text: room.shareUrl()));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.read(duelRoomServiceProvider);
    final myPlayerId = service.currentPlayerId;
    final room = _room;

    if (room != null &&
        (room.status == DuelRoomStatus.playing ||
            room.status == DuelRoomStatus.finished ||
            (room.status == DuelRoomStatus.countdown && _countdownElapsed))) {
      return DailyChallengeScreen(
        invite: ChallengeInvite(
          dateKey: room.dateKey,
          sessionIndex: 0,
          customSeed: room.seed,
          duelRoomCode: room.roomCode,
        ),
        liveDuelSnapshot: room,
        myPlayerId: myPlayerId,
        onLiveProgressChanged: _onChallengeProgressChanged,
      );
    }

    final palette = context.palette;
    final Widget bodyContent;
    if (_loading) {
      bodyContent = DuelLoadingCard(
        isHost: widget.roomCode == null || _forceCreateHost,
        roomCode: widget.roomCode,
      );
    } else if (_error != null || room == null) {
      bodyContent = DuelErrorCard(
        message: _error ?? 'Düello odasına bağlanılamadı.',
        onRetry: () {
          setState(() {
            _loading = true;
            _error = null;
          });
          unawaited(_initRoom());
        },
      );
    } else if (_waitExpired || room.status == DuelRoomStatus.expired) {
      bodyContent = DuelExpiredCard(
        roomCode: room.roomCode,
        isHost: widget.roomCode == null || _forceCreateHost,
        onCreateNewRoom: _resetAndCreateFreshRoom,
        onClose: () => Navigator.of(context).pop(),
      );
    } else if (room.status == DuelRoomStatus.countdown) {
      bodyContent = DuelCountdownCard(
        remainingSeconds: _remainingCountdownSeconds,
        myNickname: room.meFor(myPlayerId)?.nickname ?? 'Sen',
        opponentNickname: room.opponentFor(myPlayerId)?.nickname ?? 'Rakip',
      );
    } else {
      bodyContent = DuelWaitingRoomCard(
        room: room,
        remainingWaitSeconds: _remainingWaitSeconds,
        copied: _copied,
        onCopyLink: () => unawaited(_copyLink(room)),
        onShareLink: () => unawaited(_shareLink(room)),
      );
    }

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: [
                  GameKeycapButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Geri',
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Canlı 1v1 Düello',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: palette.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: bodyContent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
