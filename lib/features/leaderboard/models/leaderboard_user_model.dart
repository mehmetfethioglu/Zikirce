class LeaderboardUser {
  final int rank;
  final String username;
  final String avatarUrl;
  final int knowledgePoints;
  final int libraryLevel;
  final String leagueTier; // Bronz, Gümüş, Altın, Platin, Elmas
  final bool isCurrentUser;

  LeaderboardUser({
    required this.rank,
    required this.username,
    required this.avatarUrl,
    required this.knowledgePoints,
    required this.libraryLevel,
    required this.leagueTier,
    this.isCurrentUser = false,
  });
}
