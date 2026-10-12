import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../isometric_map/providers/ancient_garden_provider.dart';
import '../../models/daily_streak_model.dart';
import '../../providers/daily_streak_provider.dart';

class DailyStreakCelebrationDialog extends ConsumerStatefulWidget {
  final int streakDays;

  const DailyStreakCelebrationDialog({
    super.key,
    required this.streakDays,
  });

  static Future<void> show(BuildContext context, int streakDays) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DailyStreakCelebrationDialog(streakDays: streakDays),
    );
  }

  @override
  ConsumerState<DailyStreakCelebrationDialog> createState() =>
      _DailyStreakCelebrationDialogState();
}

class _DailyStreakCelebrationDialogState
    extends ConsumerState<DailyStreakCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.elasticOut,
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streakState = ref.watch(dailyStreakProvider);
    final reward = streakState.todayReward;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: const Color(0xFFF59E0B),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF97316).withValues(alpha: 0.4),
                blurRadius: 36,
                spreadRadius: 4,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.8),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 🔥 Glowing Flame Explosion Icon
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFFFBBF24), Color(0xFFEA580C)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF97316).withValues(alpha: 0.6),
                      blurRadius: 24,
                      spreadRadius: 6,
                    ),
                  ],
                ),
                child: const Center(
                  child: Text('🔥', style: TextStyle(fontSize: 48)),
                ),
              ),

              const SizedBox(height: 18),

              // Title
              const Text(
                'SERİ DEVAM EDİYOR!',
                style: TextStyle(
                  color: Color(0xFFFBBF24),
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                '${widget.streakDays} GÜN SERİSİ',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Harikasın! Günün ilk kelime bulmacasını çözerek seriyi alevlendirdin.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 20),

              // 🎁 Reward Showcase Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.warmOchre.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${streakState.dayInCycle}. Gün Ödülü: ${reward.title}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildRewardBadge('💰', '+${reward.coinReward} Altın'),
                        const SizedBox(width: 10),
                        _buildRewardBadge('🌱', '+${reward.seedReward} Tohum'),
                        if (reward.hintReward > 0) ...[
                          const SizedBox(width: 10),
                          _buildRewardBadge('💡', '+${reward.hintReward} İpucu'),
                        ],
                        if (reward.hasShieldReward) ...[
                          const SizedBox(width: 10),
                          _buildRewardBadge('🛡️', '+1 Kalkan'),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 🚀 Claim / Continue Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 6,
                    shadowColor: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                  ),
                  onPressed: () async {
                    final claimed = await ref
                        .read(dailyStreakProvider.notifier)
                        .claimTodayReward();
                    if (claimed != null && mounted) {
                      ref
                          .read(ancientGardenProvider.notifier)
                          .addCoins(claimed.coinReward);
                      ref
                          .read(ancientGardenProvider.notifier)
                          .addSeeds(claimed.seedReward);
                    }
                    if (mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('🎁', style: TextStyle(fontSize: 18)),
                      SizedBox(width: 8),
                      Text(
                        'ÖDÜLÜ TOPLA & DEVAM ET',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRewardBadge(String emoji, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
