import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../../gamification/models/surprise_chest_reward.dart';

class SurpriseChestRewardCard extends StatelessWidget {
  final SurpriseChestReward reward;
  final bool isDark;

  const SurpriseChestRewardCard({
    super.key,
    required this.reward,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    switch (reward.type) {
      case ChestRewardType.gold:
        return _GoldChestRewardCard(reward: reward, isDark: isDark);
      case ChestRewardType.diamond:
        return _DiamondChestRewardCard(reward: reward, isDark: isDark);
      case ChestRewardType.bird:
        return _BirdChestRewardCard(reward: reward, isDark: isDark);
      case ChestRewardType.legendaryBonus:
        return _LegendaryChestRewardCard(reward: reward, isDark: isDark);
    }
  }
}

class _GoldChestRewardCard extends StatelessWidget {
  final SurpriseChestReward reward;
  final bool isDark;

  const _GoldChestRewardCard({required this.reward, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2510) : const Color(0xFFFEF08A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAB308), width: 1.5),
      ),
      child: Column(
        children: [
          const Text('🪙', style: TextStyle(fontSize: 32)),
          Text(
            '+${reward.goldAmount}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFFCA8A04),
            ),
          ),
          Text(
            'Altın Kazandınız!',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFFFACC15) : const Color(0xFF854D0E),
            ),
          ),
          if (reward.isPendingYatsi) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isDark ? Colors.black38 : Colors.white70,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🌙', style: TextStyle(fontSize: 11)),
                  const SizedBox(width: 4),
                  Text(
                    'Yatsı namazı kılındığında hesaba aktarılacak',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? const Color(0xFFFDE047)
                          : const Color(0xFF78350F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiamondChestRewardCard extends StatelessWidget {
  final SurpriseChestReward reward;
  final bool isDark;

  const _DiamondChestRewardCard({required this.reward, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF102A35) : const Color(0xFFCFFAFE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF06B6D4), width: 1.5),
      ),
      child: Column(
        children: [
          const Text('💎', style: TextStyle(fontSize: 32)),
          Text(
            '+${reward.diamondAmount}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0891B2),
            ),
          ),
          Text(
            'Elmas Kazandınız!',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFF22D3EE) : const Color(0xFF155E75),
            ),
          ),
        ],
      ),
    );
  }
}

class _BirdChestRewardCard extends StatelessWidget {
  final SurpriseChestReward reward;
  final bool isDark;

  const _BirdChestRewardCard({required this.reward, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final birdFile = reward.birdFileName;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0C4A6E) : const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF0284C7), width: 1.5),
      ),
      child: Column(
        children: [
          if (birdFile != null && birdFile.isNotEmpty)
            SizedBox(
              width: 50,
              height: 50,
              child: Lottie.asset(
                birdFile,
                errorBuilder: (_, __, ___) => Text(
                  reward.birdBadge ?? '🕊️',
                  style: const TextStyle(fontSize: 32),
                ),
              ),
            )
          else
            Text(reward.birdBadge ?? '🕊️', style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 2),
          Text(
            reward.birdName ?? 'Mertebe Kuşu',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0284C7),
            ),
          ),
          Text(
            'Yeni Kuş Kilidi Açıldı! 🎉',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendaryChestRewardCard extends StatelessWidget {
  final SurpriseChestReward reward;
  final bool isDark;

  const _LegendaryChestRewardCard({required this.reward, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF312E1B) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF59E0B), width: 2),
      ),
      child: Column(
        children: [
          const Text(
            '👑 EFSANEVİ USTA BONUSU',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFFD97706),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  const Text('🪙', style: TextStyle(fontSize: 24)),
                  Text(
                    '+${reward.goldAmount}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFCA8A04),
                    ),
                  ),
                  const Text('Altın', style: TextStyle(fontSize: 10, color: Color(0xFF854D0E))),
                ],
              ),
              Column(
                children: [
                  const Text('💎', style: TextStyle(fontSize: 24)),
                  Text(
                    '+${reward.diamondAmount}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0891B2),
                    ),
                  ),
                  const Text('Elmas', style: TextStyle(fontSize: 10, color: Color(0xFF155E75))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
