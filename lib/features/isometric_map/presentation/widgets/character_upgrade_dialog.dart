import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/isometric_map/domain/models/character_stats_model.dart';
import 'package:lugat/features/isometric_map/providers/arcade_puzzle_provider.dart';

class CharacterUpgradeDialog extends ConsumerWidget {
  const CharacterUpgradeDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final puzzleState = ref.watch(arcadePuzzleProvider);
    final puzzleNotifier = ref.read(arcadePuzzleProvider.notifier);
    final stats = puzzleState.characterStats;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFFFD700), width: 2.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFD700).withValues(alpha: 0.35),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title & Resources Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bolt, color: Color(0xFFFFD700), size: 26),
                    SizedBox(width: 8),
                    Text(
                      'KAHRAMAN GELİŞTİRME',
                      style: TextStyle(
                        color: Color(0xFFFFD700),
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        shadows: [Shadow(color: Colors.black, blurRadius: 3)],
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white70),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Balances
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Row(
                    children: [
                      const Text('🪙 ', style: TextStyle(fontSize: 18)),
                      Text(
                        '${puzzleState.stackedCoins} Altın',
                        style: const TextStyle(
                          color: Color(0xFFFFD54F),
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Container(width: 1, height: 20, color: Colors.white24),
                  Row(
                    children: [
                      const Text('💎 ', style: TextStyle(fontSize: 18)),
                      Text(
                        '${puzzleState.diamonds} Elmas',
                        style: const TextStyle(
                          color: Color(0xFF38BDF8),
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Stat Upgrade Cards
            _buildUpgradeCard(
              title: 'Karakter Hızı',
              subtitle: 'Cehaletten daha hızlı kaç (${stats.movementSpeed.toStringAsFixed(2)} m/s)',
              level: stats.speedLevel,
              costText: '${stats.getSpeedUpgradeGoldCost()} 🪙',
              icon: Icons.directions_run,
              color: const Color(0xFFF59E0B),
              canAfford: puzzleState.stackedCoins >= stats.getSpeedUpgradeGoldCost(),
              onUpgrade: () => puzzleNotifier.upgradeStat(StatType.speed),
            ),

            const SizedBox(height: 10),

            _buildUpgradeCard(
              title: 'Hikmet Işık Yarıçapı',
              subtitle: 'Cehaleti uzağa püskürt (${stats.lightRadius.toStringAsFixed(1)} m)',
              level: stats.lightRadiusLevel,
              costText: '${stats.getLightUpgradeGoldCost()} 🪙',
              icon: Icons.light_mode,
              color: const Color(0xFF10B981),
              canAfford: puzzleState.stackedCoins >= stats.getLightUpgradeGoldCost(),
              onUpgrade: () => puzzleNotifier.upgradeStat(StatType.lightRadius),
            ),

            const SizedBox(height: 10),

            _buildUpgradeCard(
              title: 'Ganimet Mıknatısı',
              subtitle: 'Altınları uzaktan çek (${stats.magnetRadius.toStringAsFixed(1)} m)',
              level: stats.magnetRadiusLevel,
              costText: '${stats.getMagnetUpgradeGoldCost()} 🪙',
              icon: Icons.filter_tilt_shift,
              color: const Color(0xFF38BDF8),
              canAfford: puzzleState.stackedCoins >= stats.getMagnetUpgradeGoldCost(),
              onUpgrade: () => puzzleNotifier.upgradeStat(StatType.magnetRadius),
            ),

            const SizedBox(height: 10),

            _buildUpgradeCard(
              title: 'Cehalet Kalkanı',
              subtitle: 'Yakaladığında 1 defa korur (Stok: ${stats.shieldCount})',
              level: stats.shieldCount,
              costText: '${stats.getShieldUpgradeDiamondCost()} 💎',
              icon: Icons.shield,
              color: const Color(0xFFA855F7),
              canAfford: puzzleState.diamonds >= stats.getShieldUpgradeDiamondCost(),
              onUpgrade: () => puzzleNotifier.upgradeStat(StatType.shield),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpgradeCard({
    required String title,
    required String subtitle,
    required int level,
    required String costText,
    required IconData icon,
    required Color color,
    required bool canAfford,
    required VoidCallback onUpgrade,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.25),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [color, color.withValues(alpha: 0.7)],
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'LVL $level ⭐',
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w900,
                          fontSize: 9.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: canAfford ? onUpgrade : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: canAfford ? color : Colors.grey.shade800,
              foregroundColor: canAfford ? Colors.black : Colors.white38,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: canAfford ? 4 : 0,
            ),
            child: Text(
              costText,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
