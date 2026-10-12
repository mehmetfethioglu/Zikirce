import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/knowledge_tree/providers/skill_tree_provider.dart';
import 'package:lugat/features/pomodoro/providers/pomodoro_provider.dart';
import 'package:lugat/features/word_wheel/models/puzzle_category_model.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';
import 'package:lugat/features/word_wheel/presentation/widgets/auxiliary_word_modal.dart';
import 'package:lugat/features/word_wheel/presentation/widgets/sentence_board_widget.dart';
import 'package:lugat/features/word_wheel/presentation/widgets/word_search_grid_widget.dart';
import 'package:lugat/features/word_wheel/providers/word_wheel_provider.dart';
import 'package:lugat/features/isometric_map/presentation/screens/ancient_settlement_screen.dart';
import 'package:lugat/features/daily_streak/providers/daily_streak_provider.dart';
import 'package:lugat/features/daily_streak/presentation/widgets/daily_streak_celebration_dialog.dart';


class WordWheelScreen extends ConsumerStatefulWidget {
  const WordWheelScreen({super.key});

  @override
  ConsumerState<WordWheelScreen> createState() => _WordWheelScreenState();
}

class _WordWheelScreenState extends ConsumerState<WordWheelScreen> {
  bool _isDialogShowing = false;
  final CardSwiperController _swiperController = CardSwiperController();

  @override
  void dispose() {
    _swiperController.dispose();
    super.dispose();
  }

  void _showAuxiliaryModal(
      BuildContext context, WidgetRef ref, SentenceWord word) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return AuxiliaryWordModal(
          word: word,
          onGuessSubmitted: (guess) {
            return ref
                .read(wordWheelProvider.notifier)
                .submitAuxiliaryWordGuess(word.id, guess);
          },
          onClose: () => Navigator.of(context).pop(),
        );
      },
    );
  }

  void _showCompletionDialog(
      BuildContext context, WidgetRef ref, WordPuzzleLevel level, WordWheelState state) {
    if (_isDialogShowing) return;
    _isDialogShowing = true;

    // Extend daily streak on puzzle completion
    ref.read(dailyStreakProvider.notifier).recordPuzzleSolved().then((extended) {
      if (extended && context.mounted) {
        final streak = ref.read(dailyStreakProvider).currentStreak;
        DailyStreakCelebrationDialog.show(context, streak);
      }
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: AppColors.emeraldGreen,
        content: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.stars, color: Colors.amber, size: 56),
              const SizedBox(height: 12),
              const Text(
                "Tebrikler! Seviye Tamamlandı 🎉",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                level.knowledge.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.amberAccent,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                level.knowledge.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white70,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // Reward stats breakdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Icon(Icons.timer_outlined,
                            color: Colors.white70, size: 20),
                        const SizedBox(height: 4),
                        Text(
                          state.formattedTime,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.amber, width: 1.2),
                          ),
                          alignment: Alignment.center,
                          child: const Text('₺', style: TextStyle(color: Colors.amber, fontSize: 13, fontWeight: FontWeight.bold, height: 1.0)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "+₺${level.knowledge.rewardCoins}",
                          style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    Column(
                      children: [
                        const Icon(Icons.diamond_outlined,
                            color: Colors.cyanAccent, size: 20),
                        const SizedBox(height: 4),
                        Text(
                          "+${level.knowledge.rewardGems} Elmas",
                          style: const TextStyle(
                            color: Colors.cyanAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Action Buttons: Exit to Deck or Next Level
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            _isDialogShowing = false;
                            Navigator.of(ctx).pop();
                            ref.read(wordWheelProvider.notifier).replayLevel();
                          },
                          icon: const Icon(Icons.replay, size: 18),
                          label: const Text("Tekrar Oyna"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.emeraldGreen,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            _isDialogShowing = false;
                            Navigator.of(ctx).pop();
                            ref.read(wordWheelProvider.notifier).nextLevel();
                          },
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: const Text(
                            "Sonraki",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () {
                      _isDialogShowing = false;
                      Navigator.of(ctx).pop();
                      ref.read(wordWheelProvider.notifier).openCategorySelector();
                    },
                    icon: const Icon(Icons.grid_view_rounded, color: Colors.white70, size: 18),
                    label: const Text("Kategori Destesine Dön ↩️",
                        style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      _isDialogShowing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pomodoroState = ref.watch(pomodoroProvider);
    final puzzleState = ref.watch(wordWheelProvider);
    final puzzleNotifier = ref.read(wordWheelProvider.notifier);
    final treeState = ref.watch(skillTreeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (pomodoroState.isWordWheelLocked) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient:
                isDark ? AppColors.darkGradient : AppColors.lightGradient,
          ),
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_clock_outlined,
                        size: 72, color: AppColors.emeraldGreen),
                    const SizedBox(height: 20),
                    Text(
                      "Odaklanma Süresi Aktif ⏳",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Pomodoro odaklanma zamanındasın (${pomodoroState.remainingSeconds ~/ 60} dk kaldı).\n\n"
                      "Bulmaca alanı kilitlendi. Kütüphane Kitaplığı'nı inceleyebilirsin!",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.color
                              ?.withValues(alpha: 0.7),
                          height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emeraldGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        ref.read(pomodoroProvider.notifier).pauseTimer();
                      },
                      icon: const Icon(Icons.pause),
                      label: const Text("Sayacı Duraklat / Esnet"),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (puzzleState.isLoading || puzzleState.levels.isEmpty) {
      return const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppColors.emeraldGreen)),
      );
    }

    // Show Stacked Category Cards Deck if no active category selected
    if (puzzleState.selectedCategory == null) {
      return _buildCategorySwiperDeck(context, ref, puzzleState, treeState.knowledgePoints, isDark);
    }

    final level = puzzleState.currentLevel!;

    // Check completion popup signal
    if (puzzleState.showCompletionPopup && !_isDialogShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showCompletionDialog(context, ref, level, puzzleState);
      });
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Column(
              children: [
                // Top Action Bar with Exit Button, Coins, Timer, Category & Gems
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Exit / Back to Deck Button
                    InkWell(
                      onTap: () {
                        puzzleNotifier.openCategorySelector();
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: Colors.red.withValues(alpha: 0.4)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.arrow_back_rounded,
                                color: Colors.redAccent, size: 18),
                            SizedBox(width: 4),
                            Text("Çıkış",
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.redAccent)),
                          ],
                        ),
                      ),
                    ),

                    // Coins counter
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.amber.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.amber, width: 1.0),
                            ),
                            alignment: Alignment.center,
                            child: const Text('₺', style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold, height: 1.0)),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${puzzleState.coins}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ],

                      ),
                    ),

                    // Session Timer
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color:
                                AppColors.emeraldGreen.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.timer_outlined,
                              color: AppColors.emeraldGreen, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            puzzleState.formattedTime,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Gems counter
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.cyanAccent.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.diamond_outlined,
                              color: Colors.cyanAccent, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            "${puzzleState.gems}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Hint Toast / Message Banner
                if (puzzleState.hintMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade900.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lightbulb,
                            color: Colors.amberAccent, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            puzzleState.hintMessage!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Level completion progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: puzzleState.completionRatio,
                    minHeight: 4,
                    backgroundColor: Colors.grey.withValues(alpha: 0.2),
                    color: AppColors.emeraldGreen,
                  ),
                ),
                const SizedBox(height: 8),

                // Sentence Board
                SentenceBoardWidget(
                  sentenceWords: level.sentenceWords,
                  solvedWordIds: puzzleState.solvedWordIds,
                  flyingWord: puzzleState.flyingWord,
                  flyingTargetId: puzzleState.flyingWordTargetId,
                  onTapAuxiliary: (word) =>
                      _showAuxiliaryModal(context, ref, word),
                ),
                const SizedBox(height: 8),

                // Expanded 7x9 Word Search Grid (Direct flex layout - zero scroll interference!)
                Expanded(
                  child: Center(
                    child: WordSearchGridWidget(
                      gridMatrix: puzzleState.gridMatrix,
                      selectedCells: puzzleState.selectedGridCells,
                      hintCells: puzzleState.hintGridCells,
                      currentSelectedWord: puzzleState.currentSelectedWord,
                      onSelectionPathChanged: (cells) =>
                          puzzleNotifier.setGridSelectionPath(cells),
                      onSelectionEnd: () => puzzleNotifier.endGridSelection(),
                    ),

                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySwiperDeck(
      BuildContext context, WidgetRef ref, WordWheelState state, int kpPoints, bool isDark) {
    final categories = state.categories.isNotEmpty
        ? state.categories
        : PuzzleCategory.defaultCategories;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),

              // Top Game Currency & Stats Header (Altın 🪙 | Elmas 💎 | KP 🧠)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: (isDark ? const Color(0xFF1E293B) : Colors.white).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.emeraldGreen.withValues(alpha: 0.3)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      // Coins
                      Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.amber, width: 1.2),
                            ),
                            alignment: Alignment.center,
                            child: const Text('₺', style: TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.bold, height: 1.0)),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "${state.coins}",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),

                      Container(height: 16, width: 1, color: Colors.grey.withValues(alpha: 0.4)),

                      // Gems
                      Row(
                        children: [
                          const Icon(Icons.diamond_outlined, color: Colors.cyanAccent, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            "${state.gems}",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                      Container(height: 16, width: 1, color: Colors.grey.withValues(alpha: 0.4)),

                      // KP Points
                      Row(
                        children: [
                          const Icon(Icons.psychology, color: AppColors.emeraldGreen, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            "$kpPoints KP",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppColors.emeraldGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Title Ribbon
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  children: [
                    Text(
                      "🎴 Bulmaca Deste Kartları",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Spacer(),
                    Text(
                      "Kaydır & Oyna",
                      style: TextStyle(fontSize: 12, color: AppColors.warmOchre, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 3D Card Swiper Stack Container
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: CardSwiper(
                    controller: _swiperController,
                    cardsCount: categories.length,
                    cardBuilder: (context, index, percentX, percentY) {
                      final cat = categories[index];
                      final catTitle = cat.title;
                      final catIcon = cat.icon;
                      final catDesc = cat.description;
                      final catMascot = cat.mascot;
                      final colors = cat.colors;

                      // Calculate level progress
                      final matchingLevels = state.levels
                          .where((l) => l.category == catTitle)
                          .toList();
                      final totalInCat = matchingLevels.isEmpty ? 5 : matchingLevels.length;
                      final completedInCat = state.levels
                          .where((l) =>
                              l.category == catTitle &&
                              state.completedLevelIds.contains(l.id))
                          .length;

                      final currentLevelNo = (completedInCat < totalInCat)
                          ? completedInCat + 1
                          : totalInCat;

                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            colors: colors,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: colors.last.withValues(alpha: 0.45),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(26.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top Tag Ribbon
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    "KATEGORİ DESTEKARTI • $catMascot",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    "Seviye $currentLevelNo / $totalInCat",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const Spacer(),

                            // Large Center Category Icon Avatar
                            Center(
                              child: Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 16,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  catIcon,
                                  style: const TextStyle(fontSize: 46),
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Category Title
                            Center(
                              child: Text(
                                catTitle,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Category Description
                            Text(
                              catDesc,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),

                            const Spacer(),

                            // Progress Indicator Bar
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      "İlerleme Durumu",
                                      style: TextStyle(color: Colors.white70, fontSize: 11),
                                    ),
                                    Text(
                                      "$completedInCat / $totalInCat Tamamlandı",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: totalInCat > 0 ? completedInCat / totalInCat : 0.0,
                                    minHeight: 6,
                                    backgroundColor: Colors.black.withValues(alpha: 0.2),
                                    color: Colors.amberAccent,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // Prominent PLAY / BAŞLA ▶️ Button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: colors.last,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  elevation: 6,
                                  shadowColor: Colors.black.withValues(alpha: 0.3),
                                ),
                                onPressed: () {
                                  ref
                                      .read(wordWheelProvider.notifier)
                                      .selectCategory(catTitle);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const AncientSettlementScreen(),
                                    ),
                                  ).then((_) {
                                    ref.read(wordWheelProvider.notifier).openCategorySelector();
                                  });
                                },

                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.play_arrow_rounded, size: 28),
                                    SizedBox(width: 8),
                                    Text(
                                      "OYNA VE BAŞLA",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Swipe Hint Ribbon at Bottom
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.swipe, color: isDark ? Colors.white54 : Colors.black45, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      "Diğer kategoriler için kartı sağa/sola sürükle",
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black45,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
