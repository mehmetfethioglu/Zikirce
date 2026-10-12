import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/isometric_map/domain/models/ancient_garden_models.dart';
import 'package:lugat/features/isometric_map/providers/ancient_garden_provider.dart';

class BuildingDetailModal extends ConsumerWidget {
  final String chunkKey;
  final String itemId;

  const BuildingDetailModal({
    super.key,
    required this.chunkKey,
    required this.itemId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gardenState = ref.watch(ancientGardenProvider);
    final chunk = gardenState.chunks[chunkKey];
    final item = chunk?.placedItems.firstWhere(
      (i) => i.id == itemId,
      orElse: () => ConstructionItem(
        id: '',
        catalogId: '',
        localGridX: 0,
        localGridY: 0,
        sizeX: 1,
        sizeY: 1,
        startTime: DateTime.now(),
        totalDuration: Duration.zero,
      ),
    );

    if (item == null || item.id.isEmpty) {
      return const SizedBox.shrink();
    }

    final catalog = item.catalogItem;
    final isConstructing = item.isConstructing;
    final repairCost = item.repairCostCoins;
    final canAffordRepair = gardenState.coins >= repairCost;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.emeraldGreen.withValues(alpha: 0.4)),
                ),
                child: Center(
                  child: Text(
                    _getItemEmoji(item.catalogId),
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      catalog?.name ?? 'Kadim Yapı',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      catalog?.description ?? '',
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Status and Progress Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                if (isConstructing) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.handyman, color: AppColors.warmOchre, size: 18),
                          SizedBox(width: 6),
                          Text('İnşaat / Büyüme:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                      Text(
                        '${(item.constructionProgress * 100).toInt()}%',
                        style: const TextStyle(color: AppColors.warmOchre, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: item.constructionProgress,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.emeraldGreen),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Kalan Süre:', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      Text(
                        _formatRemaining(item.remainingDuration),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.favorite, color: Colors.redAccent, size: 18),
                          SizedBox(width: 6),
                          Text('Sağlık Durumu:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                      Text(
                        item.degradationStageName,
                        style: TextStyle(
                          color: _getHealthColor(item.healthPercentage),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: item.healthPercentage,
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(_getHealthColor(item.healthPercentage)),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.monetization_on, color: AppColors.warmOchre, size: 16),
                          SizedBox(width: 4),
                          Text('Pasif Gelir:', style: TextStyle(color: Colors.white54, fontSize: 12)),
                        ],
                      ),
                      Text(
                        '+₺${catalog?.passiveCoinsPerHour ?? 0}/Saat',
                        style: const TextStyle(color: AppColors.warmOchre, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Actions
          Row(
            children: [
              if (!isConstructing && item.healthPercentage < 1.0)
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canAffordRepair ? AppColors.emeraldGreen : Colors.grey.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.water_drop, color: Colors.cyanAccent),
                    label: Text('Bakım Yap (₺$repairCost)'),
                    onPressed: canAffordRepair
                        ? () {
                            ref.read(ancientGardenProvider.notifier).waterOrRepairItem(chunkKey, itemId);
                            Navigator.of(context).pop();
                          }
                        : null,
                  ),
                ),

              if (isConstructing)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warmOchre.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.warmOchre.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bolt, color: AppColors.warmOchre, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Bulmaca çözerek süreyi kısalt! ⚡',
                          style: TextStyle(color: AppColors.warmOchre, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Color _getHealthColor(double health) {
    if (health >= 0.70) return AppColors.emeraldGreen;
    if (health >= 0.30) return Colors.amber;
    return Colors.redAccent;
  }

  String _formatRemaining(Duration d) {
    if (d.inHours > 0) return '${d.inHours} saat ${d.inMinutes % 60} dakika';
    if (d.inMinutes > 0) return '${d.inMinutes} dakika ${d.inSeconds % 60} saniye';
    return '${d.inSeconds} saniye';
  }

  String _getItemEmoji(String id) {
    switch (id) {
      case 'olive_tree':
        return '🫒';
      case 'plane_tree':
        return '🌳';
      case 'date_palm':
        return '🌴';
      case 'vineyard':
        return '🍇';
      case 'scribe_hut':
        return '📜';
      case 'observatory':
        return '🔭';
      case 'ancient_archive':
        return '🏛️';
      case 'holy_pool':
        return '🌊';
      case 'marble_pillar':
        return '🏛️';
      case 'worker_tent':
        return '⛺';
      default:
        return '🌿';
    }
  }
}
