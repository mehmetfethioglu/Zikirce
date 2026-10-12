import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/lore_book/providers/lore_book_provider.dart';

class LoreBookScreen extends ConsumerWidget {
  const LoreBookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookState = ref.watch(loreBookProvider);
    final notifier = ref.read(loreBookProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final categories = ['Tümü', 'Tarih', 'Sağlık & Tıp', 'Uzay & Fizik'];

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Kadim Kitaplık & Lore Book 📜",
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Search bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
                child: TextField(
                  style: TextStyle(
                      color: Theme.of(context).textTheme.bodyLarge?.color),
                  onChanged: (val) => notifier.setSearchQuery(val),
                  decoration: InputDecoration(
                    hintText: "Kitaplıkta bilgi ara...",
                    hintStyle: TextStyle(
                        color: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.color
                            ?.withValues(alpha: 0.5)),
                    prefixIcon: const Icon(Icons.search,
                        color: AppColors.emeraldGreen),
                    filled: true,
                    fillColor: isDark
                        ? AppColors.darkSurface
                        : AppColors.lightSurface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                  ),
                ),
              ),

              // Category Filter Bar
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (final cat in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          selectedColor: AppColors.emeraldGreen,
                          backgroundColor: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          labelStyle: TextStyle(
                            color: bookState.selectedCategory == cat
                                ? Colors.white
                                : Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.color,
                            fontWeight: FontWeight.bold,
                          ),
                          label: Text(cat),
                          selected: bookState.selectedCategory == cat,
                          onSelected: (_) => notifier.setCategory(cat),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Unlocked Book Pages List
              Expanded(
                child: bookState.filteredEntries.isEmpty
                    ? Center(
                        child: Text(
                          "Aranan kriterde bilgi sayfası bulunamadı.",
                          style: TextStyle(
                              color: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.color
                                  ?.withValues(alpha: 0.6)),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: bookState.filteredEntries.length,
                        itemBuilder: (context, index) {
                          final item = bookState.filteredEntries[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: AppColors.emeraldGreen
                                    .withValues(alpha: 0.4),
                                width: 1.5,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Chip(
                                        backgroundColor: AppColors.emeraldGreen
                                            .withValues(alpha: 0.15),
                                        label: Text(
                                          item.category,
                                          style: const TextStyle(
                                            color: AppColors.emeraldGreen,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        "Sayfa ${item.pageNumber}",
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.color
                                              ?.withValues(alpha: 0.6),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.emeraldGreen,
                                    ),
                                  ),
                                  Divider(
                                      color: Theme.of(context)
                                          .dividerColor
                                          .withValues(alpha: 0.3),
                                      height: 24),
                                  Text(
                                    item.fullContent,
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.color
                                          ?.withValues(alpha: 0.9),
                                      height: 1.6,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      const Icon(Icons.history_edu,
                                          color: AppColors.warmOchre, size: 18),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Yazar: ${item.authorMascot}",
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.color
                                              ?.withValues(alpha: 0.7),
                                          fontSize: 12,
                                          fontStyle: FontStyle.italic,
                                        ),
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
            ],
          ),
        ),
      ),
    );
  }
}
