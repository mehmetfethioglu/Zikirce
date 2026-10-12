import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/isometric_map/domain/models/ancient_garden_models.dart';
import 'package:lugat/features/isometric_map/providers/ancient_garden_provider.dart';

class GardenShopModal extends ConsumerWidget {
  final Function(GardenCatalogItem item) onItemSelected;

  const GardenShopModal({super.key, required this.onItemSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gardenState = ref.watch(ancientGardenProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Theme adaptive color palette
    final modalBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final headerBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final chipBg = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF1F5F9);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    final categories = [
      _ShopCategoryMeta(
        category: ItemCategory.plant,
        title: 'Kadim Bitkiler & Ağaçlar',
        subtitle: 'Doğanın bereketi, pasif tohum & altın üretimi',
        iconEmoji: '🌿',
        accentColor: AppColors.emeraldGreen,
      ),
      _ShopCategoryMeta(
        category: ItemCategory.building,
        title: 'Kadim Yapılar & İlim',
        subtitle: 'Rasathane, Külliye ve kadim yapılar',
        iconEmoji: '🏛️',
        accentColor: const Color(0xFF3B82F6),
      ),
      _ShopCategoryMeta(
        category: ItemCategory.road,
        title: 'Yollar & Meydanlar',
        subtitle: 'Arnavut kaldırımı, antik taş yol ve mermer avlular',
        iconEmoji: '🛣️',
        accentColor: const Color(0xFFD97706),
      ),
      _ShopCategoryMeta(
        category: ItemCategory.decor,
        title: 'Anıtlar & Dekorasyon',
        subtitle: 'Agora prestijini artıran mermer sütunlar',
        iconEmoji: '🏺',
        accentColor: AppColors.mysticPurple,
      ),
      _ShopCategoryMeta(
        category: ItemCategory.workerTent,
        title: 'İşçi & Yaşam Alanı',
        subtitle: 'Yerleşke işçi kapasitesini artıran çadırlar',
        iconEmoji: '⛺',
        accentColor: AppColors.warmAmber,
      ),
    ];

    final sheetHeight = MediaQuery.of(context).size.height * 0.82;

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: modalBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.15),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag Handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 42,
            height: 4.5,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black26,
              borderRadius: BorderRadius.circular(3),
            ),
          ),

          // Header Area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 16, 12),
            child: Row(
              children: [
                // Shop Icon Badge
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.emeraldGreen.withValues(alpha: isDark ? 0.25 : 0.15),
                        AppColors.warmOchre.withValues(alpha: isDark ? 0.2 : 0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.emeraldGreen.withValues(alpha: 0.3),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🏛️', style: TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 12),

                // Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kadim Çarşı & Fidanlık',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Yerleşkene yeni eserler ve bereket kat',
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Close Button
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: chipBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor.withValues(alpha: 0.5)),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Resource Bar (Balances & Workers)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: headerBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // Gold Coins
                  _buildResourceBadge(
                    context: context,
                    icon: '₺',
                    value: '${gardenState.coins}',
                    label: 'Kadim Altın',
                    color: AppColors.warmOchre,
                    isDark: isDark,
                  ),
                  Container(
                    height: 24,
                    width: 1,
                    color: borderColor,
                  ),
                  // Kadim Seeds
                  _buildResourceBadge(
                    context: context,
                    iconWidget: const Icon(Icons.eco_rounded, size: 14, color: AppColors.emeraldGreen),
                    value: '${gardenState.seeds}',
                    label: 'Kadim Tohum',
                    color: AppColors.emeraldGreen,
                    isDark: isDark,
                  ),
                  Container(
                    height: 24,
                    width: 1,
                    color: borderColor,
                  ),
                  // Workers Status
                  _buildResourceBadge(
                    context: context,
                    iconWidget: const Text('👷', style: TextStyle(fontSize: 12)),
                    value: '${gardenState.idleWorkersCount}/${gardenState.workers.length}',
                    label: 'Boşta İşçi',
                    color: gardenState.idleWorkersCount > 0
                        ? (isDark ? AppColors.cyanAccent : const Color(0xFF0284C7))
                        : AppColors.coralAccent,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Vertical Feed with Horizontal Categories
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 6, bottom: 28),
              physics: const BouncingScrollPhysics(),
              itemCount: categories.length,
              itemBuilder: (context, catIndex) {
                final categoryMeta = categories[catIndex];
                final items = GardenCatalogItem.allItems
                    .where((i) => i.category == categoryMeta.category)
                    .toList();

                if (items.isEmpty) return const SizedBox.shrink();

                return _buildCategoryShelf(
                  context: context,
                  ref: ref,
                  meta: categoryMeta,
                  items: items,
                  state: gardenState,
                  isDark: isDark,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResourceBadge({
    required BuildContext context,
    String? icon,
    Widget? iconWidget,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.2 : 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
          ),
          alignment: Alignment.center,
          child: iconWidget ??
              Text(
                icon ?? '',
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  height: 1.0,
                ),
              ),
        ),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryShelf({
    required BuildContext context,
    required WidgetRef ref,
    required _ShopCategoryMeta meta,
    required List<GardenCatalogItem> items,
    required AncientGardenState state,
    required bool isDark,
  }) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final chipBg = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF1F5F9);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: meta.accentColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: meta.accentColor.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Text(
                  meta.iconEmoji,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      meta.subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  '${items.length} Çeşit',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Horizontal Carousel Cards
        SizedBox(
          height: 286,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _buildItemCard(
                context: context,
                ref: ref,
                item: item,
                meta: meta,
                state: state,
                isDark: isDark,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItemCard({
    required BuildContext context,
    required WidgetRef ref,
    required GardenCatalogItem item,
    required _ShopCategoryMeta meta,
    required AncientGardenState state,
    required bool isDark,
  }) {
    final canAfford = state.coins >= item.coinCost && state.seeds >= item.seedCost;
    final hasWorker = state.idleWorkersCount > 0 || item.category == ItemCategory.decor || item.category == ItemCategory.road;
    final isAvailable = canAfford && hasWorker;

    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      width: 204,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAvailable
              ? meta.accentColor.withValues(alpha: 0.4)
              : borderColor,
          width: isAvailable ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Preview Thumbnail
          Container(
            height: 94,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  meta.accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
                  meta.accentColor.withValues(alpha: isDark ? 0.04 : 0.02),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
            ),
            child: Stack(
              children: [
                // Centered Emoji Icon
                Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F172A).withValues(alpha: 0.7)
                          : Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: meta.accentColor.withValues(alpha: 0.2),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _getItemEmoji(item.id),
                      style: const TextStyle(fontSize: 30),
                    ),
                  ),
                ),

                // Top-Right Size Badge
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black45 : Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark ? Colors.white24 : Colors.black12,
                      ),
                    ),
                    child: Text(
                      '${item.sizeX}x${item.sizeY}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ),

                // Top-Left Passive Income or Special Tag
                if (item.passiveCoinsPerHour > 0 || item.passiveSeedsPerHour > 0)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: item.passiveCoinsPerHour > 0
                            ? AppColors.warmOchre.withValues(alpha: isDark ? 0.3 : 0.18)
                            : AppColors.emeraldGreen.withValues(alpha: isDark ? 0.3 : 0.18),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: item.passiveCoinsPerHour > 0
                              ? AppColors.warmOchre.withValues(alpha: 0.5)
                              : AppColors.emeraldGreen.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        item.passiveCoinsPerHour > 0
                            ? '+${item.passiveCoinsPerHour}₺/s'
                            : '+${item.passiveSeedsPerHour}🌱/s',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: item.passiveCoinsPerHour > 0
                              ? AppColors.warmOchre
                              : AppColors.emeraldGreen,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Details
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 3),

                // Bonus Description
                SizedBox(
                  height: 28,
                  child: Text(
                    item.bonusDescription,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.cyanAccent : const Color(0xFF0284C7),
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 4),

                // Duration & Worker specs
                Row(
                  children: [
                    Text(
                      '⏳ ${_formatDuration(item.duration)}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '👷 ${_getWorkerTypeName(item.workerType)}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Spacer(),

          // Buy Action Button
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: SizedBox(
              height: 38,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isAvailable
                      ? AppColors.emeraldGreen
                      : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                  foregroundColor: isAvailable
                      ? Colors.white
                      : (isDark ? Colors.white38 : const Color(0xFF94A3B8)),
                  elevation: isAvailable ? 2 : 0,
                  shadowColor: isAvailable
                      ? AppColors.emeraldGreen.withValues(alpha: 0.4)
                      : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isAvailable
                          ? AppColors.emeraldGreen.withValues(alpha: 0.3)
                          : Colors.transparent,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: isAvailable
                    ? () {
                        if (item.category == ItemCategory.road) {
                          _showRoadQuantityDialog(context, ref, item);
                        } else {
                          Navigator.of(context).pop();
                          onItemSelected(item);
                        }
                      }
                    : null,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Coin Price
                    Container(
                      width: 15,
                      height: 15,
                      decoration: BoxDecoration(
                        color: isAvailable
                            ? AppColors.warmOchre.withValues(alpha: 0.25)
                            : Colors.grey.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isAvailable ? AppColors.warmOchre : Colors.grey,
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '₺',
                        style: TextStyle(
                          color: isAvailable ? AppColors.warmOchre : Colors.grey,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          height: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${item.coinCost}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: isAvailable ? Colors.white : (isDark ? Colors.white54 : const Color(0xFF64748B)),
                      ),
                    ),

                    // Seed Price if any
                    if (item.seedCost > 0) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.eco_rounded, size: 12, color: AppColors.emeraldGreen),
                      const SizedBox(width: 2),
                      Text(
                        '${item.seedCost}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                          color: isAvailable ? Colors.white : (isDark ? Colors.white54 : const Color(0xFF64748B)),
                        ),
                      ),
                    ],

                    // Worker warning if missing worker
                    if (!hasWorker && item.category != ItemCategory.decor) ...[
                      const SizedBox(width: 4),
                      const Text('• 👷', style: TextStyle(fontSize: 10)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
      case 'cobblestone_path':
        return '🧱';
      case 'ancient_stone_road':
        return '🛣️';
      case 'terracotta_brick_path':
        return '🏺';
      case 'dirt_trail':
        return '🌿';
      case 'marble_plaza':
        return '✨';
      case 'grand_fountain':
        return '⛲';
      case 'worker_tent':
        return '⛺';
      default:
        return '🌿';
    }
  }

  String _getWorkerTypeName(WorkerType type) {
    switch (type) {
      case WorkerType.gardener:
        return 'Bahçıvan';
      case WorkerType.stoneMason:
        return 'Taş Ustası';
      case WorkerType.architect:
        return 'Baş Mimar';
      case WorkerType.apprentice:
        return 'Çırak';
    }
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays} Gün';
    if (d.inHours > 0) return '${d.inHours} Saat';
    return '${d.inMinutes} Dk';
  }

  void _showRoadQuantityDialog(
      BuildContext context, WidgetRef ref, GardenCatalogItem item) {
    int quantity = 10;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final modalBg =
            isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
        final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);

        return StatefulBuilder(
          builder: (context, setModalState) {
            final state = ref.watch(ancientGardenProvider);
            final totalCoinCost = item.coinCost * quantity;
            final totalSeedCost = item.seedCost * quantity;
            final canAfford = state.coins >= totalCoinCost &&
                state.seeds >= totalSeedCost;

            return Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              decoration: BoxDecoration(
                color: modalBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(
                    color: AppColors.warmOchre.withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '🛣️ ${item.name}',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Sahnede parmağınızla kesintisiz yol hattı çizebilirsiniz.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 20),

                  // Stepper [-] [ 10 Yol ] [+]
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white12,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.remove, color: Colors.white),
                        onPressed: () {
                          if (quantity > 1) {
                            setModalState(() => quantity--);
                          }
                        },
                      ),
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppColors.warmOchre.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          '$quantity Adet',
                          style: const TextStyle(
                            color: AppColors.warmOchre,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white12,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.add, color: Colors.white),
                        onPressed: () {
                          if (quantity < 100) {
                            setModalState(() => quantity++);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Quick Pack Chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [5, 10, 20, 50].map((count) {
                      final isSelected = quantity == count;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text('+$count'),
                          selected: isSelected,
                          selectedColor: AppColors.warmOchre,
                          backgroundColor: const Color(0xFF1E293B),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (_) {
                            setModalState(() => quantity = count);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Total Price Summary
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Toplam Tutar:',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        Row(
                          children: [
                            Text(
                              '💰 $totalCoinCost ₺',
                              style: TextStyle(
                                color: canAfford
                                    ? AppColors.warmOchre
                                    : Colors.redAccent,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (totalSeedCost > 0) ...[
                              const SizedBox(width: 8),
                              Text(
                                '🌱 $totalSeedCost',
                                style: const TextStyle(
                                  color: AppColors.emeraldGreen,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Start Drawing Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canAfford
                            ? AppColors.emeraldGreen
                            : Colors.grey.shade800,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: canAfford ? 4 : 0,
                      ),
                      onPressed: canAfford
                          ? () {
                              Navigator.of(ctx).pop();
                              Navigator.of(context).pop();
                              ref
                                  .read(ancientGardenProvider.notifier)
                                  .startMultiRoadPlacement(item, quantity);
                            }
                          : null,
                      child: Text(
                        '🛣️ Yolu Çizmeye Başla ($quantity Adet)',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ShopCategoryMeta {
  final ItemCategory category;
  final String title;
  final String subtitle;
  final String iconEmoji;
  final Color accentColor;

  const _ShopCategoryMeta({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.iconEmoji,
    required this.accentColor,
  });
}
