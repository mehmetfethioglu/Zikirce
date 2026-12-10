import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/league_models.dart';
import '../../../../data/models/player_progress.dart';
import '../../../daily_challenge/presentation/widgets/challenge_share_sheet.dart';
import '../../../leaderboard/domain/leaderboard_engine.dart';
import '../../../leaderboard/presentation/widgets/study_group_sheet.dart';
import '../../../leaderboard/presentation/widgets/weekly_cohort_sheet.dart';
import '../../../progress/state/retention_engine.dart';

/// Displays the player's real Divan League tier, 5-tier shield strip,
/// weekly score, countdown, promotion progress and active Streak Freeze shields.
class DivanLeagueCard extends StatelessWidget {
  const DivanLeagueCard({
    super.key,
    required this.progress,
    this.remoteLeague,
    this.localWeeklyPoints,
  });

  final PlayerProgress progress;
  final WeeklyLeagueSummary? remoteLeague;
  final int? localWeeklyPoints;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final league = RetentionEngine.leagueFor(progress);
    final activeTier =
        (remoteLeague?.tier ?? league.tierIndex).clamp(0, 4);
    final activeLeagueName = remoteLeague?.tierName ?? league.leagueName;
    final remoteMember = remoteLeague?.entries
        .where((e) => e.isCurrentPlayer)
        .firstOrNull;
    final displayWeeklyScore = remoteLeague != null
        ? (remoteMember?.weeklyScore ?? localWeeklyPoints ?? 0)
        : (localWeeklyPoints ?? league.weeklyScore);
    final subtitlePrefix = (remoteLeague != null || localWeeklyPoints != null)
        ? 'Haftalık Puan'
        : 'Divan Puanı';
    final remaining = LeaderboardEngine.formatRemaining(
      LeaderboardEngine.timeUntilWeekEnd(DateTime.now()),
    );
    const tierColors = [
      Color(0xFF3E8E7E),
      Color(0xFF274C56),
      Color(0xFFE7A84E),
      Color(0xFFD96C2C),
      Color(0xFFB57B1C),
    ];
    final badgeColor =
        tierColors[activeTier.clamp(0, tierColors.length - 1)];

    final progressRatio = _computeProgressRatio(
      league: league,
      remoteLeague: remoteLeague,
      remoteMember: remoteMember,
      displayWeeklyScore: displayWeeklyScore,
    );
    final statusMessage = _buildStatusMessage(
      league: league,
      remoteLeague: remoteLeague,
      remoteMember: remoteMember,
      displayWeeklyScore: displayWeeklyScore,
    );
    final highlightStatus = remoteLeague != null
        ? (remoteMember?.zone == LeagueCohortZone.promotion)
        : league.inPromotionZone;

    return GameTactileCard(
      padding: const EdgeInsets.all(16),
      borderColor: palette.inkOutline,
      borderRadius: 22,
      elevationDepth: 3.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LeagueHeaderRow(
            leagueName: activeLeagueName,
            scoreLabel: '$subtitlePrefix: $displayWeeklyScore',
            badgeColor: badgeColor,
            freezeCount: progress.streakFreezeCount,
            remainingLabel: remaining,
          ),
          const SizedBox(height: 12),
          _RealTierShieldStrip(activeTier: activeTier, palette: palette),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progressRatio,
              minHeight: 7,
              backgroundColor: palette.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(badgeColor),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusMessage,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: highlightStatus ? badgeColor : palette.inkMuted,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showWeeklyCohortSheet(context),
              icon: const Icon(Icons.groups_rounded, size: 17),
              label: const Text("Haftalık 20'li Lig Grubumu Gör"),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showStudyGroupSheet(context),
              icon: const Icon(Icons.menu_book_rounded, size: 17),
              label: const Text('Özel Ders Halkası / Arkadaş Ligi'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showChallengeShareSheet(context),
              icon: const Icon(Icons.sports_kabaddi_rounded, size: 17),
              label: const Text('Arkadaşına Meydan Oku (Paylaş / Kod Gir)'),
            ),
          ),
        ],
      ),
    );
  }

  double _computeProgressRatio({
    required DivanLeagueSummary league,
    required WeeklyLeagueSummary? remoteLeague,
    required WeeklyLeagueMember? remoteMember,
    required int displayWeeklyScore,
  }) {
    if (remoteLeague == null) return league.progressRatio;
    if (remoteMember == null || remoteLeague.cohortSize <= 0) {
      return displayWeeklyScore > 0 ? 0.15 : 0.0;
    }
    return ((remoteLeague.cohortSize - remoteMember.rank + 1) /
            remoteLeague.cohortSize)
        .clamp(0.08, 1.0);
  }

  String _buildStatusMessage({
    required DivanLeagueSummary league,
    required WeeklyLeagueSummary? remoteLeague,
    required WeeklyLeagueMember? remoteMember,
    required int displayWeeklyScore,
  }) {
    if (remoteLeague == null) {
      return league.nextLeagueName == null
          ? 'Zirvedesin! Allâme Divanı\'nın önde gelenlerindensin.'
          : '${league.nextLeagueName} için ${league.pointsToPromote} puan kaldı'
              '${league.inPromotionZone ? " • Yükselme Hattı!" : ""}';
    }
    if (remoteMember == null) {
      return 'Bu hafta henüz puanın yok • Bir oturumla 20\'li gruba katıl!';
    }
    final rankLabel = '#${remoteMember.rank} / ${remoteLeague.cohortSize}';
    return switch (remoteMember.zone) {
      LeagueCohortZone.promotion =>
        '$rankLabel • Yükselme Hattı (İlk ${remoteLeague.promotionCount})!',
      LeagueCohortZone.demotion =>
        '$rankLabel • Düşme hattından çıkmak için puan kazan!',
      LeagueCohortZone.safe => remoteLeague.promotionCount > 0
          ? '$rankLabel • İlk ${remoteLeague.promotionCount} ile üst lige yüksel!'
          : '$rankLabel • Zirve Divanı\'nda yerini koruyorsun.',
    };
  }
}

/// Live-connected wrapper that feeds real server weekly league state and
/// current ISO-week local points into [DivanLeagueCard].
class LiveDivanLeagueCard extends ConsumerWidget {
  const LiveDivanLeagueCard({super.key, required this.progress});

  final PlayerProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final todayKey = TurkishText.dateKey(now);
    final remoteLeague = ref.watch(weeklyLeagueProvider(todayKey)).valueOrNull;
    final localWeekly = ref.watch(dailySessionLedgerProvider).weeklyPoints(now);
    return DivanLeagueCard(
      progress: progress,
      remoteLeague: remoteLeague,
      localWeeklyPoints: localWeekly,
    );
  }
}

class _RealTierShieldStrip extends StatelessWidget {
  const _RealTierShieldStrip({
    required this.activeTier,
    required this.palette,
  });

  final int activeTier;
  final AppPalette palette;

  static const _labels = ['Çırak', 'Kâtip', 'Müderris', 'Divan', 'Allâme'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _labels.length; i++) ...[
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
              decoration: BoxDecoration(
                color: i == activeTier
                    ? palette.accent
                    : (i < activeTier ? palette.accentSoft : palette.surfaceMuted),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: i == activeTier ? palette.warm : palette.border,
                  width: i == activeTier ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    i > activeTier
                        ? Icons.lock_outline_rounded
                        : Icons.shield_rounded,
                    size: 13,
                    color: i == activeTier
                        ? Colors.white
                        : (i < activeTier ? palette.accent : palette.inkMuted),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    _labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: i == activeTier
                          ? Colors.white
                          : (i < activeTier ? palette.accent : palette.inkMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (i < _labels.length - 1) const SizedBox(width: 4),
        ],
      ],
    );
  }
}

class _LeagueHeaderRow extends StatelessWidget {
  const _LeagueHeaderRow({
    required this.leagueName,
    required this.scoreLabel,
    required this.badgeColor,
    required this.freezeCount,
    required this.remainingLabel,
  });

  final String leagueName;
  final String scoreLabel;
  final Color badgeColor;
  final int freezeCount;
  final String remainingLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: badgeColor, width: 1.5),
          ),
          child: Icon(Icons.shield_moon_rounded, color: badgeColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                leagueName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: palette.ink,
                ),
              ),
              Text(
                '$scoreLabel • $remainingLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: palette.accentSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '🛡️ $freezeCount Mühür',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: palette.accent,
            ),
          ),
        ),
      ],
    );
  }
}
