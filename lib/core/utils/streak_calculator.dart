/// Computes updated daily streak and consumed streak freeze count.
abstract final class StreakCalculator {
  static (int streak, int freezeLeft) computeNext({
    required String? lastDateStr,
    required String todayStr,
    required int currentStreak,
    required int freezeCount,
  }) {
    if (lastDateStr == null) return (1, freezeCount);
    final last = DateTime.tryParse(lastDateStr);
    final today = DateTime.tryParse(todayStr);
    if (last == null || today == null) return (1, freezeCount);
    final diff = today.difference(last).inDays;
    if (diff == 0) return (currentStreak == 0 ? 1 : currentStreak, freezeCount);
    if (diff == 1) return (currentStreak + 1, freezeCount);
    if (diff == 2 && freezeCount > 0) {
      return (currentStreak + 1, freezeCount - 1);
    }
    return (1, freezeCount);
  }
}
