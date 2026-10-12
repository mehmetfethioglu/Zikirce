import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/knowledge_tree/providers/skill_tree_provider.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';
import 'package:lugat/features/word_wheel/providers/word_wheel_provider.dart';

class SkillTreeScreen extends ConsumerStatefulWidget {
  const SkillTreeScreen({super.key});

  @override
  ConsumerState<SkillTreeScreen> createState() => _SkillTreeScreenState();
}

class _SkillTreeScreenState extends ConsumerState<SkillTreeScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final treeState = ref.watch(skillTreeProvider);
    final wordWheelState = ref.watch(wordWheelProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Collect all available categories from levels
    final categoryList = <String>['Tümü'];
    for (final level in wordWheelState.levels) {
      if (!categoryList.contains(level.category)) {
        categoryList.add(level.category);
      }
    }
    // Also include default skill categories if not present
    for (final cat in ['Tarih & Felsefe', 'Sağlık & Tıp', 'Uzay & Fizik']) {
      if (!categoryList.contains(cat)) {
        categoryList.add(cat);
      }
    }

    // Filter levels based on selected category
    final activeCategory = _selectedCategory ?? 'Tümü';
    final filteredLevels = wordWheelState.levels.where((level) {
      final solvedWords = wordWheelState.solvedWordsPerLevel[level.id] ?? {};
      final isLevelAttempted = solvedWords.isNotEmpty || wordWheelState.completedLevelIds.contains(level.id);

      if (!isLevelAttempted) return false;
      if (activeCategory == 'Tümü') return true;
      return level.category == activeCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        title: const Row(
          children: [
            Text("🌳 Bilgi Ağacı",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.emeraldGreen,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emeraldGreen.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.psychology, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    "${treeState.knowledgePoints} KP",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info Header Card
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (isDark ? const Color(0xFF1E293B) : Colors.white).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.emeraldGreen.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldGreen.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.menu_book_rounded,
                            color: AppColors.emeraldGreen, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Tamamlanan Bulmaca Cümleleri",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.emeraldGreen,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Kategori kartlarını seçerek çözülmüş kelimeleri ve kazandığın kadim bilgileri incele.",
                              style: TextStyle(
                                color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // Horizontally Scrollable Category Cards (Üstte sağa sola kayan kategori kartları)
              SizedBox(
                height: 52,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: categoryList.length,
                  itemBuilder: (ctx, index) {
                    final cat = categoryList[index];
                    final isSelected = activeCategory == cat;

                    // Calculate solved levels count for this category
                    final solvedCountInCat = wordWheelState.levels.where((l) {
                      final solved = wordWheelState.solvedWordsPerLevel[l.id] ?? {};
                      final attempted = solved.isNotEmpty || wordWheelState.completedLevelIds.contains(l.id);
                      if (!attempted) return false;
                      return cat == 'Tümü' || l.category == cat;
                    }).length;

                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (_selectedCategory == cat) {
                              _selectedCategory = null; // Toggle off if clicked again
                            } else {
                              _selectedCategory = cat == 'Tümü' ? null : cat;
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [AppColors.emeraldGreen, Color(0xFF059669)],
                                  )
                                : null,
                            color: !isSelected
                                ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                                : null,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                              width: 1.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.emeraldGreen.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getCategoryIcon(cat),
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                cat,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark ? Colors.grey.shade200 : Colors.black87),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.25)
                                      : AppColors.emeraldGreen.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  "$solvedCountInCat",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.emeraldGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 8),

              // Filter Label Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      activeCategory == 'Tümü'
                          ? "Bütün Tamamlanmış Cümleler (${filteredLevels.length})"
                          : "$activeCategory Cümleleri (${filteredLevels.length})",
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.emeraldGreen,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedCategory != null)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedCategory = null;
                          });
                        },
                        child: const Text("Filtreyi Temizle",
                            style: TextStyle(fontSize: 11, color: AppColors.warmOchre)),
                      ),
                  ],
                ),
              ),

              // Bottom Completed Sentences List View
              Expanded(
                child: filteredLevels.isEmpty
                    ? _buildEmptyStateCard(isDark, activeCategory)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: filteredLevels.length,
                        itemBuilder: (ctx, i) {
                          final level = filteredLevels[i];
                          return _buildCompletedSentenceCard(
                              context, level, wordWheelState, isDark);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getCategoryIcon(String category) {
    switch (category) {
      case 'Türk Atasözleri':
        return '📜';
      case 'Tarih & Felsefe':
        return '🏛️';
      case 'Sağlık & Tıp':
        return '🌿';
      case 'Uzay & Fizik':
        return '🔭';
      case 'Bilgelik & Hikmet':
        return '🦉';
      default:
        return '✨';
    }
  }

  Widget _buildEmptyStateCard(bool isDark, String category) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF1E293B) : Colors.white).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.emeraldGreen.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded,
                  size: 48, color: AppColors.warmOchre),
              const SizedBox(height: 12),
              Text(
                category == 'Tümü'
                    ? "Henüz Bulmaca Cümlesi Çözülmedi"
                    : "'$category' Kategorisinde Çözülen Cümle Bulunmuyor",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Bulmaca sekmesinden harfleri birleştirerek cümleleri tamamla ve kadim bilgileri buraya ekle! 🧩",
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedSentenceCard(BuildContext context, WordPuzzleLevel level,
      WordWheelState wordWheelState, bool isDark) {
    final solvedWordIds = wordWheelState.solvedWordsPerLevel[level.id] ?? {};
    final isFullyCompleted = wordWheelState.completedLevelIds.contains(level.id) ||
        solvedWordIds.length == level.sentenceWords.length;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isFullyCompleted
              ? AppColors.emeraldGreen
              : AppColors.warmOchre.withValues(alpha: 0.5),
          width: isFullyCompleted ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar with Category & Completion Badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Text(_getCategoryIcon(level.category),
                          style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        level.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.emeraldGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isFullyCompleted
                        ? AppColors.emeraldGreen
                        : AppColors.warmOchre.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isFullyCompleted ? Icons.check_circle : Icons.hourglass_top,
                        size: 14,
                        color: isFullyCompleted ? Colors.white : AppColors.warmOchre,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isFullyCompleted
                            ? "Tamamlandı ✨"
                            : "${solvedWordIds.length}/${level.sentenceWords.length} Kelime",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isFullyCompleted ? Colors.white : AppColors.warmOchre,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Sentence Reveal Section
            RichText(
              text: TextSpan(
                children: level.sentenceWords.map((sWord) {
                  final isWordSolved = solvedWordIds.contains(sWord.id) || isFullyCompleted;
                  return TextSpan(
                    text: isWordSolved ? "${sWord.text} " : "${'_' * sWord.text.length} ",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                      color: isWordSolved
                          ? (isDark ? const Color(0xFF34D399) : AppColors.emeraldGreen)
                          : (isDark ? Colors.grey.shade600 : Colors.grey.shade400),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Knowledge Card Detail Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.warmOchre.withValues(alpha: 0.2),
                    child: const Icon(Icons.lightbulb_outline_rounded,
                        color: AppColors.warmOchre, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          level.knowledge.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          level.knowledge.description,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
