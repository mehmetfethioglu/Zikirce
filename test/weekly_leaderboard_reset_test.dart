import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/cloud_models.dart';
import 'package:lugat/data/models/league_models.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/features/daily_challenge/data/daily_session_ledger.dart';
import 'package:lugat/features/leaderboard/domain/leaderboard_engine.dart';
import 'package:lugat/features/leaderboard/presentation/widgets/leaderboard_period_banner.dart';
import 'package:lugat/features/stats/presentation/widgets/divan_league_card.dart';
import 'package:lugat/features/stats/presentation/widgets/profile_leaderboard_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ScopedFakeCloudSync extends NoopCloudSyncService {
  _ScopedFakeCloudSync(this.byScope);

  final Map<String, DailyLeaderboardSummary?> byScope;

  @override
  bool get isEnabled => true;

  @override
  CloudIdentity get identity => const CloudIdentity(
        playerId: 'me_weekly_1',
        secretToken: 'tok_1234567890123456',
        nickname: 'Mektepli',
      );

  @override
  Future<DailyLeaderboardSummary?> fetchDailyLeaderboard({
    required String dateKey,
    String scope = 'daily',
  }) async {
    return byScope[scope];
  }
}

void main() {
  test('DailySessionLedger.weeklyPoints sums Monday..Sunday and excludes prior Sunday',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ledger = DailySessionLedger(prefs);

    // 2026-12-06 is Sunday (W49), 2026-12-07..09 is Mon..Wed (W50)
    await ledger.addBonusPoints(dateKey: '2026-12-06', points: 500);
    await ledger.addBonusPoints(dateKey: '2026-12-07', points: 120);
    await ledger.addBonusPoints(dateKey: '2026-12-09', points: 80);

    expect(ledger.weeklyPoints(DateTime(2026, 12, 9)), 200);
    expect(ledger.weeklyPoints(DateTime(2026, 12, 6)), 500);
    // Next Monday 2026-12-14 resets to 0
    expect(ledger.weeklyPoints(DateTime(2026, 12, 14)), 0);
  });

  test('LeaderboardEngine.isoWeekDateRange and formatWeekRangeLabel handle same & cross-month weeks',
      () {
    final sameMonth = LeaderboardEngine.isoWeekDateRange(DateTime(2026, 12, 9));
    expect(sameMonth.start, DateTime(2026, 12, 7));
    expect(sameMonth.end, DateTime(2026, 12, 13));
    expect(
      LeaderboardEngine.formatWeekRangeLabel(sameMonth.start, sameMonth.end),
      '7–13 Ara',
    );

    final crossMonth = LeaderboardEngine.isoWeekDateRange(DateTime(2026, 12, 3));
    expect(crossMonth.start, DateTime(2026, 11, 30));
    expect(crossMonth.end, DateTime(2026, 12, 6));
    expect(
      LeaderboardEngine.formatWeekRangeLabel(crossMonth.start, crossMonth.end),
      '30 Kas–6 Ara',
    );
  });

  testWidgets(
      'ProfileLeaderboardCard weekly tab shows period banner, weekly scores without all-time total, and fresh-week empty state',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final cloud = _ScopedFakeCloudSync({
      'daily': const DailyLeaderboardSummary(
        dateKey: '2026-12-09',
        scope: 'daily',
        totalPlayers: 1,
        playerRank: 1,
        playerScore: 100,
        playerTotalScore: 9999,
        topEntries: [
          LeaderboardEntry(
            playerId: 'me_weekly_1',
            nickname: 'Mektepli',
            score: 100,
            elapsedMs: 12000,
            rank: 1,
            isCurrentPlayer: true,
            totalScore: 9999,
          ),
        ],
      ),
      'weekly': const DailyLeaderboardSummary(
        dateKey: '2026-12-09',
        scope: 'weekly',
        weekKey: '2026-W50',
        weekStartDate: '2026-12-07',
        weekEndDate: '2026-12-13',
        totalPlayers: 1,
        playerRank: 1,
        playerScore: 250,
        playerTotalScore: 9999,
        topEntries: [
          LeaderboardEntry(
            playerId: 'me_weekly_1',
            nickname: 'Mektepli',
            score: 250,
            elapsedMs: 0,
            rank: 1,
            isCurrentPlayer: true,
            totalScore: 9999,
          ),
        ],
      ),
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          cloudSyncServiceProvider.overrideWithValue(cloud),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(child: ProfileLeaderboardCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LeaderboardPeriodBanner), findsOneWidget);
    expect(find.text('9999 Puan'), findsOneWidget);

    await tester.tap(find.text('Bu Hafta'));
    await tester.pumpAndSettle();

    expect(find.text('Haftalık Sıralama'), findsOneWidget);
    expect(find.textContaining('7–13 Ara • Sıfırlanmaya'), findsOneWidget);
    expect(find.text('250 P'), findsOneWidget);
    expect(find.text('Mektepli • Bu Hafta 250 Puan'), findsOneWidget);
    // All-time total 9999 must NOT appear inside weekly entries
    expect(find.text('9999 Puan'), findsNothing);

    // Fresh week empty state
    final emptyCloud = _ScopedFakeCloudSync({
      'daily': const DailyLeaderboardSummary(
        dateKey: '2026-12-14',
        totalPlayers: 0,
        topEntries: [],
      ),
      'weekly': const DailyLeaderboardSummary(
        dateKey: '2026-12-14',
        scope: 'weekly',
        weekKey: '2026-W51',
        weekStartDate: '2026-12-14',
        weekEndDate: '2026-12-20',
        totalPlayers: 0,
        topEntries: [],
      ),
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          cloudSyncServiceProvider.overrideWithValue(emptyCloud),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(child: ProfileLeaderboardCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bu Hafta'));
    await tester.pumpAndSettle();

    expect(
      find.text('Yeni hafta başladı! Bu haftanın tablosuna ilk giren sen ol!'),
      findsOneWidget,
    );
  });

  testWidgets(
      'DivanLeagueCard displays server weekly tier and reset weekly score instead of cumulative total',
      (tester) async {
    final highLifetimeProgress = PlayerProgress.initial().copyWith(
      totalStarsEarned: 120,
      sessionsCompleted: 50,
    );
    const freshRemoteLeague = WeeklyLeagueSummary(
      weekKey: '2026-W50',
      tier: 2,
      tierName: 'Müderris Ligi',
      cohortId: 1,
      cohortSize: 0,
      maxCohortSize: 20,
      promotionCount: 0,
      demotionCount: 0,
      entries: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DivanLeagueCard(
            progress: highLifetimeProgress,
            remoteLeague: freshRemoteLeague,
            localWeeklyPoints: 0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Müderris Ligi'), findsOneWidget);
    expect(find.textContaining('Haftalık Puan: 0'), findsOneWidget);
    expect(
      find.text('Bu hafta henüz puanın yok • Bir oturumla 20\'li gruba katıl!'),
      findsOneWidget,
    );
    expect(find.textContaining('Divan Puanı:'), findsNothing);
  });
}
