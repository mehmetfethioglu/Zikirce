import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/duel_models.dart';

class DuelLoadingCard extends StatelessWidget {
  const DuelLoadingCard({
    super.key,
    required this.isHost,
    this.roomCode,
  });

  final bool isHost;
  final String? roomCode;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(color: palette.accent),
        const SizedBox(height: 14),
        Text(
          isHost
              ? 'Canlı düello odası kuruluyor...'
              : 'Düello odasına bağlanılıyor ($roomCode)...',
          style: TextStyle(fontWeight: FontWeight.w700, color: palette.ink),
        ),
      ],
    );
  }
}

class DuelErrorCard extends StatelessWidget {
  const DuelErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_rounded, size: 42, color: palette.coral),
          const SizedBox(height: 10),
          Text(
            message,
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
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class DuelCountdownCard extends StatelessWidget {
  const DuelCountdownCard({
    super.key,
    required this.remainingSeconds,
    required this.myNickname,
    required this.opponentNickname,
  });

  final int remainingSeconds;
  final String myNickname;
  final String opponentNickname;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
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
            '$remainingSeconds',
            style: TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w900,
              color: palette.coral,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$myNickname  vs  $opponentNickname',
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
}

class DuelWaitingRoomCard extends StatelessWidget {
  const DuelWaitingRoomCard({
    super.key,
    required this.room,
    required this.remainingWaitSeconds,
    required this.copied,
    required this.onCopyLink,
    required this.onShareLink,
  });

  final DuelRoomSnapshot room;
  final int remainingWaitSeconds;
  final bool copied;
  final VoidCallback onCopyLink;
  final VoidCallback onShareLink;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final clamped = remainingWaitSeconds.clamp(0, 60);
    final mins = (clamped ~/ 60).toString().padLeft(2, '0');
    final secs = (clamped % 60).toString().padLeft(2, '0');
    final urgent = clamped <= 15;
    final timerColor = urgent ? palette.coral : palette.accent;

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
            'Bu bekleme ekranında kal. Arkadaşın 1 dakika içinde linki açtığı anda 3-2-1 sayımıyla ikiniz de aynı anda başlarsınız.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: timerColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: timerColor.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 17, color: timerColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Link Geçerlilik Süresi',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: palette.ink,
                        ),
                      ),
                    ),
                    Text(
                      '$mins:$secs',
                      key: const Key('duel_wait_timer'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: timerColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: clamped / 60.0,
                    minHeight: 6,
                    backgroundColor: palette.border.withValues(alpha: 0.45),
                    valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                  onPressed: onCopyLink,
                  icon: Icon(
                    copied ? Icons.check_rounded : Icons.copy_rounded,
                    color: palette.accent,
                  ),
                  tooltip: 'Linki Kopyala',
                ),
              ],
            ),
          ),
          if (copied) ...[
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
            onPressed: onShareLink,
          ),
        ],
      ),
    );
  }
}

class DuelExpiredCard extends StatelessWidget {
  const DuelExpiredCard({
    super.key,
    required this.roomCode,
    required this.isHost,
    required this.onCreateNewRoom,
    required this.onClose,
  });

  final String roomCode;
  final bool isHost;
  final VoidCallback onCreateNewRoom;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: const EdgeInsets.all(22),
      borderColor: palette.coral,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.hourglass_disabled_rounded, size: 44, color: palette.coral),
          const SizedBox(height: 10),
          Text(
            'Düello Linkinin Süresi Doldu',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: palette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isHost
                ? '$roomCode odasına 1 dakika içinde rakip katılmadı. Hemen yeni bir 1 dakikalık link oluşturabilirsin.'
                : '$roomCode düello linkinin 1 dakikalık süresi dolmuş. Yeni bir oda açıp arkadaşını davet edebilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
          const SizedBox(height: 16),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: palette.accent,
            icon: Icons.refresh_rounded,
            label: 'Yeni Link Oluştur',
            onPressed: onCreateNewRoom,
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onClose,
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }
}
