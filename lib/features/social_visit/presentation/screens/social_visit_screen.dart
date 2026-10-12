import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/social_visit/providers/social_visit_provider.dart';

class SocialVisitScreen extends ConsumerWidget {
  const SocialVisitScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitState = ref.watch(socialVisitProvider);
    final notifier = ref.read(socialVisitProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final friend = visitState.activeFriend;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Kütüphane Ziyaretleri & Hediye ☕",
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Chip(
              backgroundColor: AppColors.emeraldGreen,
              label: Text(
                "❤️ ${visitState.friendshipPoints} Puan",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Friend Picker Tabs
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    for (int i = 0; i < visitState.friends.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          selectedColor: AppColors.emeraldGreen,
                          backgroundColor: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          labelStyle: TextStyle(
                            color: visitState.activeVisitedIndex == i
                                ? Colors.white
                                : Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.color,
                            fontWeight: FontWeight.bold,
                          ),
                          label: Text(visitState.friends[i].ownerName),
                          selected: visitState.activeVisitedIndex == i,
                          onSelected: (_) => notifier.selectFriend(i),
                        ),
                      ),
                  ],
                ),
              ),

              // Visited Library Card
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    friend.libraryTitle,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.emeraldGreen,
                                    ),
                                  ),
                                  Text(
                                    "Sahibi: ${friend.ownerName} (Seviye ${friend.level})",
                                    style: TextStyle(
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.color
                                            ?.withValues(alpha: 0.7),
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                              const Icon(Icons.deck,
                                  size: 40, color: AppColors.warmOchre),
                            ],
                          ),
                          Divider(
                              color: Theme.of(context)
                                  .dividerColor
                                  .withValues(alpha: 0.3),
                              height: 32),
                          Text(
                            "Kütüphane Atmosferi & Dekorasyon:",
                            style: TextStyle(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.color
                                    ?.withValues(alpha: 0.6),
                                fontSize: 12,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "🏛️ Stil: ${friend.decorStyle}",
                            style: TextStyle(
                              color: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.color,
                              fontSize: 16,
                            ),
                          ),
                          const Spacer(),

                          // Gifts placed on desk
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.emeraldGreen
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.table_restaurant,
                                    color: AppColors.emeraldGreen),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    friend.hasCoffeeGift || friend.hasBookGift
                                        ? "Masadaki Hediyeler: ${friend.hasCoffeeGift ? '☕ Kahve ' : ''}${friend.hasBookGift ? '📚 Nadir Kitap' : ''}"
                                        : "Çalışma masası henüz hediye almadı. İlk kahveyi sen ikram et!",
                                    style: TextStyle(
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.color,
                                        fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Gift Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.warmOchre,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  onPressed: friend.hasCoffeeGift
                                      ? null
                                      : () => notifier.leaveCoffeeGift(),
                                  icon: const Icon(Icons.coffee),
                                  label: Text(
                                    friend.hasCoffeeGift
                                        ? "Kahve Bırakıldı"
                                        : "Kahve İkram Et ☕ (+20 Puan)",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.mysticPurple,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  onPressed: friend.hasBookGift
                                      ? null
                                      : () => notifier.leaveBookGift(),
                                  icon: const Icon(Icons.menu_book),
                                  label: Text(
                                    friend.hasBookGift
                                        ? "Kitap Bırakıldı"
                                        : "Kitap Hediye Et 📚 (+35 Puan)",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
