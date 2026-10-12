import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/library_decor/providers/decor_provider.dart';

class LibraryDecorScreen extends ConsumerWidget {
  const LibraryDecorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decorState = ref.watch(decorProvider);
    final decorNotifier = ref.read(decorProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Kütüphane Restorasyonu 🏛️",
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppColors.warmOchre.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.warmOchre, width: 1.2),
                  ),
                  alignment: Alignment.center,
                  child: const Text('₺', style: TextStyle(color: AppColors.warmOchre, fontSize: 12, fontWeight: FontWeight.bold, height: 1.0)),
                ),
                const SizedBox(width: 5),
                Text("${decorState.coins}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(width: 12),

                const Icon(Icons.diamond, color: AppColors.cyanAccent),
                const SizedBox(width: 4),
                Text("${decorState.gems}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          )
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
        child: SafeArea(
          child: ListView.builder(
            padding: const EdgeInsets.all(20.0),
            itemCount: decorState.items.length,
            itemBuilder: (context, index) {
              final item = decorState.items[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item.name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).textTheme.bodyLarge?.color,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.emeraldGreen,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "Seviye ${item.level}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text("Stil Seçimi (3 Farklı Dekorasyon):",
                          style: TextStyle(
                            color: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.color
                                ?.withValues(alpha: 0.6),
                            fontSize: 12,
                          )),
                      const SizedBox(height: 8),

                      // 3 Style selection toggle
                      Row(
                        children: [
                          for (int i = 0; i < item.styleNames.length; i++)
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    decorNotifier.selectStyle(item.id, i),
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: item.selectedStyleIndex == i
                                        ? AppColors.emeraldGreen
                                        : (isDark
                                            ? AppColors.darkBackground
                                            : AppColors.lightCard),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: item.selectedStyleIndex == i
                                          ? Colors.white
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    item.styleNames[i],
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: item.selectedStyleIndex == i
                                          ? Colors.white
                                          : Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.color,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Maliyet: ₺${item.upgradeCostCoins}",
                            style: const TextStyle(
                                color: AppColors.warmOchre,
                                fontSize: 13,
                                fontWeight: FontWeight.w600),
                          ),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.emeraldGreen,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () {
                              final success =
                                  decorNotifier.upgradeItem(item.id);
                              if (!success) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Yetersiz Altın!"),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              }
                            },
                            child: const Text("Yükselt ⬆️"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
