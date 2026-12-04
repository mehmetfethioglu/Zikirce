import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/puzzle_level.dart';
import 'lobby_books_shelf.dart';

export 'lobby_books_shelf.dart' show KulliyatBooksShelf;

class DailyChallengeHeroCard extends StatelessWidget {
  const DailyChallengeHeroCard({
    super.key,
    required this.todayDone,
    required this.todayScore,
    required this.streakDays,
    required this.onStart,
  });

  final bool todayDone;
  final int? todayScore;
  final int streakDays;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return GameTactileCard(
      padding: const EdgeInsets.all(18),
      color: palette.surface,
      borderColor: palette.inkOutline,
      borderRadius: 22,
      elevationDepth: 3.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroHeaderRow(streakDays: streakDays, palette: palette),
          const SizedBox(height: 10),
          Text(
            todayDone && todayScore != null
                ? 'Bugünkü Skor: $todayScore / 27'
                : '27 Harf, 27 Soru: Kaçını Bileceksin?',
            style: TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w900,
              color: palette.ink,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            todayDone
                ? 'Günlük serini korudun. Skorunu yükseltmek için yeniden yarışabilirsin.'
                : 'Her harfte süreli bir lügat sorusu — pas geç, 2. turda yakala!',
            style: TextStyle(
              fontSize: 12.5,
              color: palette.inkMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          TactileGameButton(
            color: palette.coral,
            foregroundColor: Colors.white,
            compact: true,
            icon: todayDone ? Icons.replay_rounded : Icons.play_arrow_rounded,
            label: todayDone ? 'Yeniden Yarış' : '27 Soruya Başla',
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}

class _HeroHeaderRow extends StatelessWidget {
  const _HeroHeaderRow({required this.streakDays, required this.palette});

  final int streakDays;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.accentSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.accent.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.donut_large_rounded, size: 13, color: palette.accent),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'GÜNÜN MEYDAN OKUMASI • 27 SORU',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: palette.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (streakDays > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: palette.warmSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 14,
                  color: palette.coral,
                ),
                const SizedBox(width: 3),
                Text(
                  '$streakDays gün',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class ActiveBookSessionCard extends StatelessWidget {
  const ActiveBookSessionCard({
    super.key,
    required this.pack,
    required this.doneCount,
    required this.totalCount,
    required this.quoteCount,
    required this.onQuoteCountChanged,
    required this.onStartSession,
  });

  final QuotePack pack;
  final int doneCount;
  final int totalCount;
  final int quoteCount;
  final void Function(int count) onQuoteCountChanged;
  final VoidCallback onStartSession;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return GameTactileCard(
      padding: const EdgeInsets.all(18),
      borderColor: palette.inkOutline,
      borderRadius: 22,
      elevationDepth: 3.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: palette.warmSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'AKTİF RİSALE ESERİ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: palette.coral,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$doneCount / $totalCount vecize',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(pack.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 3),
          Text(
            pack.subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: totalCount == 0 ? 0 : doneCount / totalCount,
              minHeight: 7,
              backgroundColor: palette.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
            ),
          ),
          const SizedBox(height: 14),
          QuoteCountSelectorRow(
            quoteCount: quoteCount,
            onQuoteCountChanged: onQuoteCountChanged,
          ),
          const SizedBox(height: 14),
          TactileGameButton(
            expanded: true,
            color: palette.accent,
            icon: Icons.play_arrow_rounded,
            label: 'Oturumu Başlat ($quoteCount Vecize)',
            onPressed: onStartSession,
          ),
        ],
      ),
    );
  }
}
