import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/daily_quests/providers/daily_quest_provider.dart';

class DailyQuestsDialog extends ConsumerWidget {
  const DailyQuestsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questState = ref.watch(dailyQuestProvider);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.local_fire_department,
                      color: AppColors.warmOchre, size: 28),
                  SizedBox(width: 8),
                  Text("Günlük Seri",
                      style: TextStyle(
                          fontWeight: FontWeight.bold)),
                ],
              ),
              Chip(
                backgroundColor: AppColors.emeraldGreen,
                label: Text(
                  "${questState.streakDays}. Gün Serisi 🔥",
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text("Görevleri tamamla, katlanan altın kazan!",
              style: TextStyle(
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withValues(alpha: 0.6),
                  fontSize: 12)),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final q in questState.quests)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(q.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      "${q.description} (${q.currentAmount}/${q.targetAmount})",
                      style: TextStyle(
                          color: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.color
                              ?.withValues(alpha: 0.6),
                          fontSize: 12)),
                  trailing: q.isCompleted
                      ? const Icon(Icons.check_circle,
                          color: AppColors.emeraldGreen)
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.warmOchre,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                          ),
                          onPressed: () {
                            ref
                                .read(dailyQuestProvider.notifier)
                                .claimQuestReward(q.id);
                          },
                          child: Text("+${q.rewardCoins} Altın",
                              style: const TextStyle(fontSize: 11)),
                        ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("Kapat"),
        )
      ],
    );
  }
}
