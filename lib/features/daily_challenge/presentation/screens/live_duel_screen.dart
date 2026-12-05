import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/challenge_invite.dart';
import '../../domain/duel_models.dart';
import '../../state/daily_challenge_state.dart';
import 'daily_challenge_screen.dart';

/// Real-time 1v1 Duel coordinator:
/// 1) Waiting room (share 1-tap link -> opponent opens directly)
/// 2) Synchronized 3-2-1 countdown when both players are ready
/// 3) Launches identical-seed [DailyChallengeScreen] with live opponent HUD.
class LiveDuelScreen extends ConsumerStatefulWidget {
  const LiveDuelScreen.host({super.key}) : roomCode = null;

  const LiveDuelScreen.join({
    super.key,
    required String this.roomCode,
  });

  final String? roomCode;

  @override
  ConsumerState<LiveDuelScreen> createState() => _LiveDuelScreenState();
}

class _LiveDuelScreenState extends ConsumerState<LiveDuelScreen> {
  DuelRoomSnapshot? _room;
  String? _error;
  bool _loading = true;
  bool _copied = false;
  bool _countdownElapsed = false;

  StreamSubscription<DuelRoomSnapshot>? _sub;
  Timer? _countdownTimer;
  final Stopwatch _countdownWatch = Stopwatch();
  int _countdownInitialMs = 0;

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
    _countdownWatch.stop();
    super.dispose();
  }

  Future<void> _initRoom() async {
    final service = ref.read(duelRoomServiceProvider);
    final nickname = ref.read(playerNicknameProvider);
    try {
      final snap = widget.roomCode == null
          ? await service.createRoom(nickname: nickname)
          : await service.joinRoom(widget.roomCode!, nickname: nickname);
      if (!mounted) return;
      _applySnapshot(snap);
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

  void _applySnapshot(DuelRoomSnapshot next) {
    if (next.status == DuelRoomStatus.countdown &&
        !_countdownWatch.isRunning &&
        !_countdownElapsed) {
      _countdownInitialMs = next.initialCountdownRemainingMs;
      if (_countdownInitialMs <= 0) {
        _countdownElapsed = true;
      } else {
        _countdownWatch
          ..reset()
          ..start();
        _countdownTimer?.cancel();
        _countdownTimer = Timer.periodic(
          const Duration(milliseconds: 100),
          (_) {
            if (!mounted) return;
            if (_countdownWatch.elapsedMilliseconds >= _countdownInitialMs) {
              _countdownTimer?.cancel();
              _countdownWatch.stop();
              setState(() => _countdownElapsed = true);
            } else {
              setState(() {});
            }
          },
        );
      }
    } else if (next.status == DuelRoomStatus.playing ||
        next.status == DuelRoomStatus.finished) {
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

  int get _remainingCountdownSeconds {
    final remMs =
        (_countdownInitialMs - _countdownWatch.elapsedMilliseconds).clamp(0, 10000);
    return ((remMs + 999) ~/ 1000).clamp(1, 5);
  }

  void _onChallengeProgressChanged(DailyChallengeState st) {
    final room = _room;
    if (room == null) return;
    final letter = st.isFinished ? 'Z' : st.activeQuestion.letter;
    final score = st.isFinished ? st.earnedPoints : st.livePoints;
    final sig =
        '${st.activeIndex}:$letter:${st.resolvedCount}:${st.correctCount}:$score:${st.isFinished}';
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
    final msg = 'Cühela • Canlı 27 Soru Düellosu\n'
        'Linke tıkla, aynı anda 3-2-1 sayımıyla yarışalım!\n'
        '${room.shareUrl()}';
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
                  child: _buildBody(palette, room, myPlayerId),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    AppPalette palette,
    DuelRoomSnapshot? room,
    String myPlayerId,
  ) {
    if (_loading) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: palette.accent),
          const SizedBox(height: 14),
          Text(
            widget.roomCode == null
                ? 'Canlı düello odası kuruluyor...'
                : 'Düello odasına bağlanılıyor (${widget.roomCode})...',
            style: TextStyle(fontWeight: FontWeight.w700, color: palette.ink),
          ),
        ],
      );
    }

    if (_error != null || room == null) {
      return GameTactileCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 42, color: palette.coral),
            const SizedBox(height: 10),
            Text(
              _error ?? 'Düello odasına bağlanılamadı.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 14),
            TactileGameButton(
              expanded: true,
              compact: true,
              color: palette.accent,
              label: 'Tekrar Dene',
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                unawaited(_initRoom());
              },
            ),
          ],
        ),
      );
    }

    if (room.status == DuelRoomStatus.countdown) {
      final me = room.meFor(myPlayerId);
      final opp = room.opponentFor(myPlayerId);
      return GameTactileCard(
        padding: const EdgeInsets.all(24),
        borderColor: palette.accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'EŞZAMANLI BAŞLANGIÇ',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                color: palette.accent,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$_remainingCountdownSeconds',
              style: TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w900,
                color: palette.coral,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${me?.nickname ?? 'Sen'}  vs  ${opp?.nickname ?? 'Rakip'}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Aynı 27 soru çarkı aynı anda başlıyor!',
              style: TextStyle(fontSize: 13, color: palette.inkMuted),
            ),
          ],
        ),
      );
    }

    // Waiting for opponent
    return GameTactileCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.sports_kabaddi_rounded, size: 42, color: palette.coral),
          const SizedBox(height: 10),
          Text(
            'Rakip Bekleniyor...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: palette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Aşağıdaki linki arkadaşına gönder. Linke tıkladığı anda 3-2-1 sayımıyla aynı anda başlarsınız.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: palette.warmSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.warm),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ODA KODU',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: palette.inkMuted,
                        ),
                      ),
                      Text(
                        room.roomCode,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                          color: palette.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => unawaited(_copyLink(room)),
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    color: palette.accent,
                  ),
                  tooltip: 'Linki Kopyala',
                ),
              ],
            ),
          ),
          if (_copied) ...[
            const SizedBox(height: 6),
            Text(
              'Düello linki kopyalandı!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: palette.accent,
              ),
            ),
          ],
          const SizedBox(height: 14),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: palette.coral,
            icon: Icons.share_rounded,
            label: 'Düello Linkini Paylaş',
            onPressed: () => unawaited(_shareLink(room)),
          ),
        ],
      ),
    );
  }
}
