import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/challenge_invite.dart';
import '../../domain/duel_models.dart';
import '../screens/daily_challenge_screen.dart';
import '../screens/live_duel_screen.dart';

/// Arkadaşına Meydan Oku: kendi 27 Soru kodunu paylaşma/kopyalama ve
/// arkadaştan gelen meydan okuma kodunu/linkini açma paneli.
Future<void> showChallengeShareSheet(
  BuildContext context, {
  ChallengeInvite? presetInvite,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ChallengeShareSheet(presetInvite: presetInvite),
  );
}

class _ChallengeShareSheet extends ConsumerStatefulWidget {
  const _ChallengeShareSheet({this.presetInvite});

  final ChallengeInvite? presetInvite;

  @override
  ConsumerState<_ChallengeShareSheet> createState() =>
      _ChallengeShareSheetState();
}

class _ChallengeShareSheetState extends ConsumerState<_ChallengeShareSheet> {
  final TextEditingController _ctrl = TextEditingController();
  String? _error;
  bool _copied = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  ChallengeInvite _resolveInvite() {
    if (widget.presetInvite != null) return widget.presetInvite!;
    final todayKey = TurkishText.dateKey(DateTime.now());
    final ledger = ref.read(dailySessionLedgerProvider);
    final sessionsDone = ledger.sessionsCompletedToday(todayKey);
    final todayScore = ledger.todayPoints(todayKey);
    return ChallengeInvite(
      dateKey: todayKey,
      sessionIndex: sessionsDone > 0 ? (sessionsDone - 1).clamp(0, 99) : 0,
      targetScore: todayScore > 0 ? todayScore : null,
    );
  }

  Future<void> _copyCode(ChallengeInvite invite) async {
    setState(() => _copied = true);
    try {
      await Clipboard.setData(ClipboardData(text: invite.toDisplayCode()));
    } catch (_) {}
  }

  Future<void> _shareInvite(ChallengeInvite invite) async {
    final scoreLine = invite.targetScore != null
        ? 'Hedefim: ${invite.targetScore} Puan — Beni geçebilir misin?\n'
        : 'Aynı 27 Harf, 27 Soru oturumunda benimle yarış!\n';
    final msg = 'Cühela • 27 Harf, 27 Soru (${invite.dateKey})\n'
        '$scoreLine'
        'Kod: ${invite.toDisplayCode()}\n'
        'Bağlantı: ${invite.toShareUrl()}';
    await SharePlus.instance.share(ShareParams(text: msg));
  }

  void _joinByCode() {
    final duelCode = DuelRoomLink.tryParse(_ctrl.text);
    if (duelCode != null) {
      final nav = Navigator.of(context);
      nav.pop();
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => LiveDuelScreen.join(roomCode: duelCode),
        ),
      );
      return;
    }

    final parsed = ChallengeInvite.tryParse(_ctrl.text);
    if (parsed == null) {
      setState(() {
        _error = 'Geçerli bir kod (örn. K7M4P9 veya CUHELA-20261205-0-180) veya link gir.';
      });
      return;
    }
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => DailyChallengeScreen(invite: parsed),
      ),
    );
  }

  void _startLiveHostDuel() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => const LiveDuelScreen.host(autoShare: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final invite = _resolveInvite();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: palette.border, width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.sports_kabaddi_rounded,
                      color: palette.coral,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Arkadaşına Meydan Oku',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: palette.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                      tooltip: 'Kapat',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Canlı düello kurduğunda 1 dakikalık bekleme odan açılır ve paylaşım penceresi gelir; arkadaşın tıkladığı anda 3-2-1 sayımıyla aynı anda başlarsınız.',
                  style: TextStyle(
                    fontSize: 13,
                    color: palette.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                TactileGameButton(
                  expanded: true,
                  compact: true,
                  color: palette.accent,
                  icon: Icons.bolt_rounded,
                  label: 'Canlı Düello Kur & Link Paylaş',
                  onPressed: _startLiveHostDuel,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invite.targetScore != null
                                  ? 'MEYDAN OKUMA KODUN (HEDEF: ${invite.targetScore} P)'
                                  : 'BUGÜNÜN MEYDAN OKUMA KODU',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: palette.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            SelectableText(
                              invite.toDisplayCode(),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: palette.ink,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => unawaited(_copyCode(invite)),
                        icon: Icon(
                          _copied ? Icons.check_rounded : Icons.copy_rounded,
                          color: palette.accent,
                        ),
                        tooltip: 'Kodu Kopyala',
                      ),
                    ],
                  ),
                ),
                if (_copied) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Kod kopyalandı!',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: palette.accent,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TactileGameButton(
                  expanded: true,
                  compact: true,
                  color: palette.coral,
                  icon: Icons.share_rounded,
                  label: 'Arkadaşına Meydan Oku • Paylaş',
                  onPressed: () => unawaited(_shareInvite(invite)),
                ),
                const SizedBox(height: 18),
                Divider(color: palette.border),
                const SizedBox(height: 12),
                Text(
                  'Gelen Kodu Gir',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _ctrl,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _joinByCode(),
                  decoration: InputDecoration(
                    hintText: 'CUHELA-20261205-0-250 veya link yapıştır',
                    errorText: _error,
                    prefixIcon: Icon(Icons.link_rounded, color: palette.accent),
                  ),
                ),
                const SizedBox(height: 10),
                TactileGameButton(
                  expanded: true,
                  compact: true,
                  color: palette.accent,
                  icon: Icons.play_arrow_rounded,
                  label: 'Düelloya Başla',
                  onPressed: _joinByCode,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
