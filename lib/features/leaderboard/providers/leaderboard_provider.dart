import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/leaderboard/models/leaderboard_user_model.dart';

class LeaderboardState {
  final String currentLeague; // Altın Lig default
  final List<LeaderboardUser> users;
  final int daysRemainingInSeason;

  LeaderboardState({
    this.currentLeague = 'Altın Ligi 🏆',
    required this.users,
    this.daysRemainingInSeason = 3,
  });

  LeaderboardUser? get currentUser =>
      users.firstWhere((u) => u.isCurrentUser, orElse: () => users.first);

  LeaderboardState copyWith({
    String? currentLeague,
    List<LeaderboardUser>? users,
    int? daysRemainingInSeason,
  }) {
    return LeaderboardState(
      currentLeague: currentLeague ?? this.currentLeague,
      users: users ?? this.users,
      daysRemainingInSeason: daysRemainingInSeason ?? this.daysRemainingInSeason,
    );
  }
}

class LeaderboardNotifier extends StateNotifier<LeaderboardState> {
  LeaderboardNotifier()
      : super(LeaderboardState(
          users: [
            LeaderboardUser(
              rank: 1,
              username: 'İbn-i Haldun',
              avatarUrl: 'Sokrates',
              knowledgePoints: 2450,
              libraryLevel: 12,
              leagueTier: 'Altın Ligi 🏆',
            ),
            LeaderboardUser(
              rank: 2,
              username: 'Bilge Kütüphaneci (Sen)',
              avatarUrl: 'Sen',
              knowledgePoints: 1850,
              libraryLevel: 8,
              leagueTier: 'Altın Ligi 🏆',
              isCurrentUser: true,
            ),
            LeaderboardUser(
              rank: 3,
              username: 'Farabi Alimi',
              avatarUrl: 'Einstein',
              knowledgePoints: 1620,
              libraryLevel: 7,
              leagueTier: 'Altın Ligi 🏆',
            ),
            LeaderboardUser(
              rank: 4,
              username: 'Hypatia Öğrencisi',
              avatarUrl: 'Sokrates',
              knowledgePoints: 1400,
              libraryLevel: 6,
              leagueTier: 'Altın Ligi 🏆',
            ),
            LeaderboardUser(
              rank: 5,
              username: 'Ali Kuşçu',
              avatarUrl: 'Einstein',
              knowledgePoints: 1100,
              libraryLevel: 5,
              leagueTier: 'Altın Ligi 🏆',
            ),
          ],
        ));

  void updatePoints(int additionalKP) {
    final updatedList = state.users.map((u) {
      if (u.isCurrentUser) {
        return LeaderboardUser(
          rank: u.rank,
          username: u.username,
          avatarUrl: u.avatarUrl,
          knowledgePoints: u.knowledgePoints + additionalKP,
          libraryLevel: u.libraryLevel,
          leagueTier: u.leagueTier,
          isCurrentUser: true,
        );
      }
      return u;
    }).toList();

    // Re-sort ranks
    updatedList.sort((a, b) => b.knowledgePoints.compareTo(a.knowledgePoints));

    final reRanked = List<LeaderboardUser>.generate(updatedList.length, (i) {
      final u = updatedList[i];
      return LeaderboardUser(
        rank: i + 1,
        username: u.username,
        avatarUrl: u.avatarUrl,
        knowledgePoints: u.knowledgePoints,
        libraryLevel: u.libraryLevel,
        leagueTier: u.leagueTier,
        isCurrentUser: u.isCurrentUser,
      );
    });

    state = state.copyWith(users: reRanked);
  }
}

final leaderboardProvider =
    StateNotifierProvider<LeaderboardNotifier, LeaderboardState>((ref) {
  return LeaderboardNotifier();
});
