import 'package:flutter/foundation.dart';

import '../../../data/models/player_progress.dart';

@immutable
class DailyQuestItem {
  const DailyQuestItem({
    required this.id,
    required this.title,
    required this.progress,
    required this.target,
    required this.rewardCoins,
    required this.isClaimed,
  });

  static const String questQuotesId = 'q_quotes';
  static const String questSemanticId = 'q_semantic';
  static const String questEnrichId = 'q_enrich';

  final String id;
  final String title;
  final int progress;
  final int target;
  final int rewardCoins;
  final bool isClaimed;

  bool get isCompleted => progress >= target;
  double get ratio => target <= 0 ? 0.0 : (progress / target).clamp(0.0, 1.0);

  static List<DailyQuestItem> fromProgress(
    PlayerProgress progress,
    String todayKey,
  ) {
    final sameDay = progress.dailyQuestDate == todayKey;
    final quotesDone = sameDay ? progress.dailyQuotesCompleted : 0;
    final semanticDone = sameDay ? progress.dailySemanticSolves : 0;
    final enrichDone = sameDay ? progress.dailyEnrichmentCount : 0;
    final claimed = sameDay ? progress.claimedDailyQuestIds : const <String>{};

    return [
      DailyQuestItem(
        id: questQuotesId,
        title: '2 vecize tamamla',
        progress: quotesDone.clamp(0, 2),
        target: 2,
        rewardCoins: 20,
        isClaimed: claimed.contains(questQuotesId),
      ),
      DailyQuestItem(
        id: questSemanticId,
        title: '4 kelimeyi anlamından çöz',
        progress: semanticDone.clamp(0, 4),
        target: 4,
        rewardCoins: 15,
        isClaimed: claimed.contains(questSemanticId),
      ),
      DailyQuestItem(
        id: questEnrichId,
        title: '3 ek kelime veya pekiştirme',
        progress: enrichDone.clamp(0, 3),
        target: 3,
        rewardCoins: 20,
        isClaimed: claimed.contains(questEnrichId),
      ),
    ];
  }
}
