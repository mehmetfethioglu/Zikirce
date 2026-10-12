import 'package:flutter_riverpod/flutter_riverpod.dart';

class DailyQuest {
  final String id;
  final String title;
  final String description;
  final int targetAmount;
  final int currentAmount;
  final int rewardCoins;
  final bool isCompleted;

  DailyQuest({
    required this.id,
    required this.title,
    required this.description,
    required this.targetAmount,
    required this.currentAmount,
    required this.rewardCoins,
    this.isCompleted = false,
  });

  DailyQuest copyWith({
    int? currentAmount,
    bool? isCompleted,
  }) {
    return DailyQuest(
      id: id,
      title: title,
      description: description,
      targetAmount: targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      rewardCoins: rewardCoins,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class DailyQuestState {
  final int streakDays;
  final List<DailyQuest> quests;

  DailyQuestState({
    this.streakDays = 4, // 4-day streak
    required this.quests,
  });

  DailyQuestState copyWith({
    int? streakDays,
    List<DailyQuest>? quests,
  }) {
    return DailyQuestState(
      streakDays: streakDays ?? this.streakDays,
      quests: quests ?? this.quests,
    );
  }
}

class DailyQuestNotifier extends StateNotifier<DailyQuestState> {
  DailyQuestNotifier()
      : super(DailyQuestState(
          quests: [
            DailyQuest(
              id: 'q1',
              title: 'Kelime Üstadı',
              description: '2 kelime bulmacasını tamamla',
              targetAmount: 2,
              currentAmount: 1,
              rewardCoins: 200,
            ),
            DailyQuest(
              id: 'q2',
              title: 'Bilgi Paylaşımı',
              description: '1 Günlük Kartı sosyal medyada paylaş',
              targetAmount: 1,
              currentAmount: 1,
              rewardCoins: 150,
              isCompleted: true,
            ),
            DailyQuest(
              id: 'q3',
              title: 'Cömert Kütüphaneci',
              description: '1 arkadaşının masasına kahve ikram et',
              targetAmount: 1,
              currentAmount: 0,
              rewardCoins: 250,
            ),
          ],
        ));

  void claimQuestReward(String questId) {
    state = state.copyWith(
      quests: state.quests.map((q) {
        if (q.id == questId) {
          return q.copyWith(isCompleted: true);
        }
        return q;
      }).toList(),
    );
  }
}

final dailyQuestProvider =
    StateNotifierProvider<DailyQuestNotifier, DailyQuestState>((ref) {
  return DailyQuestNotifier();
});
