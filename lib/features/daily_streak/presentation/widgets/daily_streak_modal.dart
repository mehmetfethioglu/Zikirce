import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../isometric_map/providers/ancient_garden_provider.dart';
import '../../models/daily_streak_model.dart';
import '../../providers/daily_streak_provider.dart';

class DailyStreakModal extends ConsumerStatefulWidget {
  const DailyStreakModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const DailyStreakModal(),
    );
  }

  @override
  ConsumerState<DailyStreakModal> createState() => _DailyStreakModalState();
}

class _DailyStreakModalState extends ConsumerState<DailyStreakModal>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streakState = ref.watch(dailyStreakProvider);
    final gardenState = ref.watch(ancientGardenProvider);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: AppColors.warmOchre.withValues(alpha: 0.6),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.7),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: AppColors.warmOchre.withValues(alpha: 0.15),
              blurRadius: 32,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 🌟 Header Ribbon
            _buildHeader(streakState),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  children: [
                    // 🔥 Broken Streak Repair Banner
                    if (streakState.isBroken && streakState.brokenStreakCount > 0)
                      _buildBrokenRepairCard(streakState, gardenState.coins),

                    // 🛡️ Shield Used Banner
                    if (streakState.wasFreezeUsedToday)
                      _buildShieldUsedBanner(),

                    // 📅 7-Day Interactive Ribbon
                    _buildSevenDayRibbon(streakState),

                    const SizedBox(height: 16),

                    // 🎯 Today Status & Action Card
                    _buildTodayStatusCard(streakState),

                    const SizedBox(height: 16),

                    // 🛡️ Streak Freeze Shield Shop Row
                    _buildShieldInfoRow(streakState, gardenState.coins),
                  ],
                ),
              ),
            ),

            // ❌ Close Button
            _buildCloseButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(DailyStreakState state) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          // Animated Fire Icon
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              final scale = 1.0 + _animController.value * 0.15;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF97316).withValues(alpha: 0.5),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('🔥', style: TextStyle(fontSize: 26)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${state.currentStreak} GÜN SERİSİ',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (state.currentStreak > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFF59E0B), width: 1),
                        ),
                        child: Text(
                          '${state.dayInCycle}. Gün',
                          style: const TextStyle(
                            color: Color(0xFFFBBF24),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  state.isPlayedToday
                      ? 'Bugünün serisi güvende! 🌟'
                      : 'Her gün en az 1 bulmaca çöz, alevi canlı tut!',
                  style: TextStyle(
                    color: state.isPlayedToday ? AppColors.emeraldGreen : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Max Streak Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                const Text('REKOR', style: TextStyle(color: Colors.white54, fontSize: 8, fontWeight: FontWeight.bold)),
                Text(
                  '🏆 ${state.maxStreak}',
                  style: const TextStyle(color: AppColors.warmOchre, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrokenRepairCard(DailyStreakState state, int userCoins) {
    const repairCost = 150;
    final canAfford = userCoins >= repairCost;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF7F1D1D).withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEF4444)),
      ),
      child: Row(
        children: [
          const Text('💔', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Serin Kırıldı!',
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${state.brokenStreakCount} günlük serin kayboldu. Kurtarmak ister misin?',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: canAfford ? const Color(0xFFF59E0B) : Colors.grey.shade700,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              if (canAfford) {
                ref.read(ancientGardenProvider.notifier).deductCoins(repairCost);
                final success = await ref.read(dailyStreakProvider.notifier).repairStreak();
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✨ Serin başarıyla kurtarıldı! Alev tekrar parlıyor! 🔥'),
                      backgroundColor: Color(0xFF10B981),
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Yetersiz altın! Seriyi kurtarmak için 150 Altın gerekiyor.'),
                    backgroundColor: Color(0xFFEF4444),
                  ),
                );
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💰 $repairCost', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShieldUsedBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0369A1).withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF38BDF8)),
      ),
      child: const Row(
        children: [
          Text('🛡️', style: TextStyle(fontSize: 22)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Seri Koruma Kalkanı dünü telafi etti ve serini kurtardı!',
              style: TextStyle(color: Color(0xFFBAE6FD), fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSevenDayRibbon(DailyStreakState state) {
    final currentDayInCycle = state.dayInCycle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '7 Günlük Ödül Döngüsü',
              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
            ),
            Text(
              '7. Gün: 🎁 Büyük Sandık',
              style: TextStyle(color: AppColors.warmOchre, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 106,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: StreakRewardItem.standardCycle.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final item = StreakRewardItem.standardCycle[index];
              final isPast = index + 1 < currentDayInCycle;
              final isToday = index + 1 == currentDayInCycle;
              final isCompleted = isPast || (isToday && state.isPlayedToday);

              return _buildDayCard(item, isPast, isToday, isCompleted, state);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDayCard(
    StreakRewardItem item,
    bool isPast,
    bool isToday,
    bool isCompleted,
    DailyStreakState state,
  ) {
    Color borderColor;
    Color bgColor;

    if (isCompleted) {
      borderColor = AppColors.emeraldGreen;
      bgColor = const Color(0xFF064E3B).withValues(alpha: 0.6);
    } else if (isToday) {
      borderColor = const Color(0xFFF59E0B);
      bgColor = const Color(0xFF78350F).withValues(alpha: 0.5);
    } else {
      borderColor = Colors.white12;
      bgColor = const Color(0xFF1E293B).withValues(alpha: 0.6);
    }

    return Container(
      width: 76,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: isToday ? 2 : 1.2),
        boxShadow: isToday
            ? [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Day Header
          Text(
            '${item.day}. Gün',
            style: TextStyle(
              color: isToday ? const Color(0xFFFBBF24) : Colors.white70,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
            ),
          ),

          // Icon / Chest
          if (item.isSpecialChest)
            const Text('🎁', style: TextStyle(fontSize: 22))
          else if (item.hasShieldReward)
            const Text('🛡️', style: TextStyle(fontSize: 20))
          else if (item.hintReward > 0)
            const Text('💡', style: TextStyle(fontSize: 20))
          else
            const Text('💰', style: TextStyle(fontSize: 20)),

          // Reward text
          Text(
            '+${item.coinReward}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),

          // Status check
          if (isCompleted)
            const Icon(Icons.check_circle, color: AppColors.emeraldGreen, size: 14)
          else if (isToday)
            const Text('🔥', style: TextStyle(fontSize: 12))
          else
            const Icon(Icons.lock_outline, color: Colors.white30, size: 13),
        ],
      ),
    );
  }

  Widget _buildTodayStatusCard(DailyStreakState state) {
    final reward = state.todayReward;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.warmOchre.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: state.isPlayedToday
                      ? AppColors.emeraldGreen.withValues(alpha: 0.2)
                      : const Color(0xFFF59E0B).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(state.isPlayedToday ? '✅' : '🎯', style: const TextStyle(fontSize: 20)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.isPlayedToday ? 'Günün Bulmacası Tamamlandı!' : 'Günün Görevi: 1 Bulmaca Çöz',
                      style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ödül: +${reward.coinReward} Altın • +${reward.seedReward} Tohum' +
                          (reward.hintReward > 0 ? ' • +${reward.hintReward} İpucu' : '') +
                          (reward.hasShieldReward ? ' • 🛡️ 1 Kalkan' : ''),
                      style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Claim Button
          if (state.isPlayedToday && !state.isClaimedToday)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emeraldGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 4,
                ),
                onPressed: () async {
                  final claimed = await ref.read(dailyStreakProvider.notifier).claimTodayReward();
                  if (claimed != null && mounted) {
                    ref.read(ancientGardenProvider.notifier).addCoins(claimed.coinReward);
                    ref.read(ancientGardenProvider.notifier).addSeeds(claimed.seedReward);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('🎉 +${claimed.coinReward} Altın & +${claimed.seedReward} Tohum hesabına eklendi!'),
                        backgroundColor: AppColors.emeraldGreen,
                      ),
                    );
                  }
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('🎁', style: TextStyle(fontSize: 16)),
                    SizedBox(width: 8),
                    Text('ÖDÜLÜ TOPLA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
            )
          else if (state.isClaimedToday)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text('✨ Bugünün ödülü toplandı. Yarın tekrar gel!', style: TextStyle(color: Colors.white54, fontSize: 11.5, fontWeight: FontWeight.w500)),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text('💡 Herhangi bir bulmaca çözünce ödül açılacak!', style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w500)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildShieldInfoRow(DailyStreakState state, int userCoins) {
    const shieldCost = 200;
    final canAfford = userCoins >= shieldCost;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Text('🛡️', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seri Koruma Kalkanı: ${state.streakFreezeCount} Adet',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'Giremediğin gün serini otomatik korur.',
                  style: TextStyle(color: Colors.white54, fontSize: 10),
                ),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: canAfford ? AppColors.warmOchre.withValues(alpha: 0.2) : Colors.white10,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            onPressed: () async {
              if (canAfford) {
                ref.read(ancientGardenProvider.notifier).deductCoins(shieldCost);
                await ref.read(dailyStreakProvider.notifier).addFreezeShield();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('🛡️ 1 adet Seri Koruma Kalkanı satın alındı!'),
                      backgroundColor: Color(0xFF0284C7),
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Yetersiz altın! Kalkan için 200 Altın gerekiyor.'),
                    backgroundColor: Color(0xFFEF4444),
                  ),
                );
              }
            },
            child: const Text(
              '+ Kalkan (💰 200)',
              style: TextStyle(color: AppColors.warmOchre, fontSize: 10.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCloseButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(color: Colors.white12, shape: BoxShape.circle),
          child: const Icon(Icons.close, color: Colors.white70, size: 20),
        ),
      ),
    );
  }
}
