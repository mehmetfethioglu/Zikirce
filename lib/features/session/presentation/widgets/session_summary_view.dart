import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_celebration_overlay.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../leaderboard/presentation/widgets/rank_up_popup_dialog.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../state/session_state.dart';

class SessionSummaryView extends StatefulWidget {
  const SessionSummaryView({
    super.key,
    required this.state,
    required this.onNewSession,
    required this.onReturnLobby,
  });

  final MultiQuoteSessionState state;
  final VoidCallback onNewSession;
  final VoidCallback onReturnLobby;

  @override
  State<SessionSummaryView> createState() => _SessionSummaryViewState();
}

class _SessionSummaryViewState extends State<SessionSummaryView> {
  Timer? _popupTimer;
  bool _popupShown = false;

  @override
  void initState() {
    super.initState();
    final rankChange = widget.state.rankChange;
    if (rankChange != null) {
      _popupTimer = Timer(const Duration(milliseconds: 350), () {
        if (!mounted || _popupShown) return;
        _popupShown = true;
        unawaited(showRankUpPopup(context, event: rankChange));
      });
    }
  }

  @override
  void dispose() {
    _popupTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final state = widget.state;

    return ColoredBox(
      color: palette.canvas,
      child: SafeArea(
        child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                  children: [
                    _SummaryHeaderCard(state: state),
                    const SizedBox(height: 18),
                    Text(
                      'Oturum Vecizeleri',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final slot in state.session.quotes)
                      _SummaryQuoteCard(quote: slot.quote),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  border: Border(top: BorderSide(color: palette.border)),
                ),
                child: Row(
                  children: [
                    OutlinedButton(
                      onPressed: widget.onReturnLobby,
                      child: const Text('Lobiye Dön'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TactileGameButton(
                        expanded: true,
                        compact: true,
                        icon: Icons.replay_rounded,
                        label: 'Yeni Oturum Başlat',
                        onPressed: widget.onNewSession,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Positioned.fill(
            child: GameCelebrationOverlay(burstNonce: 1),
          ),
        ],
      ),
    ),
    );
  }
}

class _SummaryHeaderCard extends StatelessWidget {
  const _SummaryHeaderCard({required this.state});

  final MultiQuoteSessionState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              final lit = i < state.earnedStars;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  lit ? Icons.star_rounded : Icons.star_border_rounded,
                  size: i == 1 ? 42 : 34,
                  color: lit ? palette.warm : palette.border,
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Text(
            'Oturum Tamamlandı',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${state.session.pack.title} • ${state.session.quotes.length} vecize',
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.warmSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.toll_rounded, size: 17, color: palette.warm),
                    const SizedBox(width: 6),
                    Text(
                      '+${state.earnedCoins} Akçe Kazanıldı',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: palette.warm,
                      ),
                    ),
                  ],
                ),
              ),
              if (state.earnedIrfanPoints > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: palette.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.stars_rounded, size: 17, color: palette.accent),
                      const SizedBox(width: 5),
                      Text(
                        '+${state.earnedIrfanPoints} İrfan Puanı',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: palette.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              if (state.earnedRunTimeSeconds > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B3A42),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.directions_run_rounded,
                        size: 17,
                        color: Color(0xFFE7A84E),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '+${state.earnedRunTimeSeconds} sn Koşu Süresi',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFF6E2B3),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatMiniTile(
                label: 'Tahta',
                value:
                    '${state.foundWords.length}/${state.session.targetWordCount}',
              ),
              const SizedBox(width: 8),
              _StatMiniTile(
                label: 'Tahmin',
                value: '${state.totalCorrectGuesses}/${state.totalBlanks}',
              ),
              const SizedBox(width: 8),
              _StatMiniTile(
                label: 'En İyi Kombo',
                value: 'x${state.sessionBestCombo}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryQuoteCard extends StatelessWidget {
  const _SummaryQuoteCard({required this.quote});

  final PuzzleLevel quote;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            quote.renderFullSentence(),
            style: TextStyle(
              fontFamily: AppTheme.serifFamily,
              fontSize: 15.5,
              height: 1.5,
              color: palette.ink,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  quote.source,
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => QuoteShareStudioScreen(level: quote),
                  ),
                ),
                icon: const Icon(Icons.ios_share_rounded, size: 19),
                tooltip: 'Kart Stüdyosunda Paylaş',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatMiniTile extends StatelessWidget {
  const _StatMiniTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: palette.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: palette.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
