import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/isometric_map/providers/ancient_garden_provider.dart';


class RevivalRitualDialog extends ConsumerWidget {
  const RevivalRitualDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ancientGardenProvider);

    int totalRepairCost = 0;
    int affectedItemsCount = 0;
    for (final chunk in state.chunks.values) {
      if (chunk.isUnlocked) {
        for (final item in chunk.placedItems) {
          if (!item.isConstructing && item.healthPercentage < 1.0) {
            totalRepairCost += item.repairCostCoins;
            affectedItemsCount++;
          }
        }
      }
    }

    final ritualCost = (totalRepairCost * 0.75).round();
    final canAfford = state.coins >= ritualCost;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: const Color(0xFF0F172A),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [AppColors.cyanAccent, Color(0xFF0284C7)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.cyanAccent.withValues(alpha: 0.4),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Text('💧', style: TextStyle(fontSize: 36)),
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'Kadim Canlandırma Ritüeli',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Vadideki tüm solmuş bitkileri sula ve çatlamış binaları tek dokunuşla %100 canlılığa kavuştur!',
              style: TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bakım Yapılacak Varlıklar:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Text(
                        '$affectedItemsCount Adet',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('İndirimli Toplu Maliyet:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: AppColors.warmOchre.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.warmOchre, width: 1.0),
                            ),
                            alignment: Alignment.center,
                            child: const Text('₺', style: TextStyle(color: AppColors.warmOchre, fontSize: 10, fontWeight: FontWeight.bold, height: 1.0)),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '₺$ritualCost',
                            style: const TextStyle(
                              color: AppColors.warmOchre,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),

                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Vazgeç', style: TextStyle(color: Colors.white54)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canAfford ? AppColors.cyanAccent : Colors.grey.shade800,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: canAfford && affectedItemsCount > 0
                        ? () {
                            ref.read(ancientGardenProvider.notifier).performRevivalRitual();
                            Navigator.of(context).pop();
                          }
                        : null,
                    child: const Text(
                      'Ritüeli Başlat ✨',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
