import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/services/progress_persistence_service.dart';
import 'package:lugat/features/word_wheel/models/puzzle_category_model.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';
import 'package:lugat/features/word_wheel/services/supabase_puzzle_service.dart';
import 'package:lugat/features/word_wheel/services/word_grid_generator.dart';

class WordWheelState {
  final bool isLoading;
  final List<PuzzleCategory> categories;
  final List<WordPuzzleLevel> levels;
  final int currentLevelIndex;
  final String? selectedCategory;
  final Set<int> solvedWordIds;
  final Map<int, Set<int>> solvedWordsPerLevel;
  final Set<int> completedLevelIds;
  final List<List<String>> gridMatrix;
  final List<GridCell> selectedGridCells;
  final Set<GridCell> hintGridCells;
  final String currentSelectedWord;
  final bool isLevelCompleted;
  final String? flyingWord;
  final int? flyingWordTargetId;
  final SentenceWord? activeAuxiliaryWord;
  final String? hintMessage;
  final int coins;
  final int gems;
  final int elapsedSeconds;
  final bool showCompletionPopup;

  WordWheelState({
    this.isLoading = true,
    this.categories = const [],
    this.levels = const [],
    this.currentLevelIndex = 0,
    this.selectedCategory,
    this.solvedWordIds = const {},
    this.solvedWordsPerLevel = const {},
    this.completedLevelIds = const {},
    this.gridMatrix = const [],
    this.selectedGridCells = const [],
    this.hintGridCells = const {},
    this.currentSelectedWord = '',
    this.isLevelCompleted = false,
    this.flyingWord,
    this.flyingWordTargetId,
    this.activeAuxiliaryWord,
    this.hintMessage,
    this.coins = 150,
    this.gems = 10,
    this.elapsedSeconds = 0,
    this.showCompletionPopup = false,
  });

  WordPuzzleLevel? get currentLevel =>
      levels.isNotEmpty && currentLevelIndex < levels.length
          ? levels[currentLevelIndex]
          : null;

  double get completionRatio {
    if (currentLevel == null || currentLevel!.sentenceWords.isEmpty) return 0.0;
    return solvedWordIds.length / currentLevel!.sentenceWords.length;
  }

  String get formattedTime {
    final minutes = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (elapsedSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  WordWheelState copyWith({
    bool? isLoading,
    List<PuzzleCategory>? categories,
    List<WordPuzzleLevel>? levels,
    int? currentLevelIndex,
    String? selectedCategory,
    Set<int>? solvedWordIds,
    Map<int, Set<int>>? solvedWordsPerLevel,
    Set<int>? completedLevelIds,
    List<List<String>>? gridMatrix,
    List<GridCell>? selectedGridCells,
    Set<GridCell>? hintGridCells,
    String? currentSelectedWord,
    bool? isLevelCompleted,
    String? flyingWord,
    int? flyingWordTargetId,
    SentenceWord? activeAuxiliaryWord,
    String? hintMessage,
    int? coins,
    int? gems,
    int? elapsedSeconds,
    bool? showCompletionPopup,
    bool clearFlying = false,
    bool clearActiveAuxiliary = false,
    bool clearHintMessage = false,
    bool clearSelectedCategory = false,
  }) {
    return WordWheelState(
      isLoading: isLoading ?? this.isLoading,
      categories: categories ?? this.categories,
      levels: levels ?? this.levels,
      currentLevelIndex: currentLevelIndex ?? this.currentLevelIndex,
      selectedCategory: clearSelectedCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      solvedWordIds: solvedWordIds ?? this.solvedWordIds,
      solvedWordsPerLevel: solvedWordsPerLevel ?? this.solvedWordsPerLevel,
      completedLevelIds: completedLevelIds ?? this.completedLevelIds,
      gridMatrix: gridMatrix ?? this.gridMatrix,
      selectedGridCells: selectedGridCells ?? this.selectedGridCells,
      hintGridCells: hintGridCells ?? this.hintGridCells,
      currentSelectedWord: currentSelectedWord ?? this.currentSelectedWord,
      isLevelCompleted: isLevelCompleted ?? this.isLevelCompleted,
      flyingWord: clearFlying ? null : (flyingWord ?? this.flyingWord),
      flyingWordTargetId: clearFlying
          ? null
          : (flyingWordTargetId ?? this.flyingWordTargetId),
      activeAuxiliaryWord: clearActiveAuxiliary
          ? null
          : (activeAuxiliaryWord ?? this.activeAuxiliaryWord),
      hintMessage:
          clearHintMessage ? null : (hintMessage ?? this.hintMessage),
      coins: coins ?? this.coins,
      gems: gems ?? this.gems,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      showCompletionPopup: showCompletionPopup ?? this.showCompletionPopup,
    );
  }
}

class WordWheelNotifier extends StateNotifier<WordWheelState> {
  Timer? _sessionTimer;

  WordWheelNotifier() : super(WordWheelState()) {
    loadLevels();
  }

  Future<void> loadLevels() async {
    state = state.copyWith(isLoading: true);

    // 1. Supabase'den veya yerel varsayılanlardan Kategori Kartlarını Yükle
    final categories = await SupabasePuzzleService.instance.fetchCategories();

    // 2. Supabase'den veya yerel JSON'dan Seviyeleri Yükle
    final parsedLevels = await SupabasePuzzleService.instance.fetchLevels();

    if (parsedLevels.isNotEmpty) {
      // 3. Yerel İlerlemeyi Yükle
      final savedProgress = await ProgressPersistenceService.loadProgress();

      final savedCoins = savedProgress['coins'] as int?;
      final savedGems = savedProgress['gems'] as int?;
      final savedCompleted = savedProgress['completedLevelIds'] as Set<int>?;
      final savedSolvedMap = savedProgress['solvedWordsPerLevel'] as Map<int, Set<int>>?;

      final initialSolvedMap = savedSolvedMap != null
          ? Map<int, Set<int>>.from(savedSolvedMap)
          : <int, Set<int>>{};
      final initialCompleted = savedCompleted != null
          ? Set<int>.from(savedCompleted)
          : <int>{};

      // 4. Bulut İlerlemesini Çek ve Birleştir
      try {
        final cloudProgress = await SupabasePuzzleService.instance.fetchUserCloudProgress();
        final cloudCompleted = cloudProgress['completedLevelIds'] as Set<int>? ?? {};
        final cloudSolvedMap = cloudProgress['solvedWordsPerLevel'] as Map<int, Set<int>>? ?? {};

        initialCompleted.addAll(cloudCompleted);
        cloudSolvedMap.forEach((lvlId, words) {
          initialSolvedMap.putIfAbsent(lvlId, () => {}).addAll(words);
        });
      } catch (_) {}

      state = state.copyWith(
        categories: categories,
        coins: savedCoins ?? state.coins,
        gems: savedGems ?? state.gems,
        solvedWordsPerLevel: initialSolvedMap,
        completedLevelIds: initialCompleted,
      );

      _initLevel(parsedLevels, 0);
    } else {
      state = state.copyWith(
        isLoading: false,
        categories: categories,
        levels: [],
      );
    }
  }

  void _persistProgress() {
    ProgressPersistenceService.saveProgress(
      coins: state.coins,
      gems: state.gems,
      kp: 450, // Default base KP
      completedLevelIds: state.completedLevelIds,
      solvedWordsPerLevel: state.solvedWordsPerLevel,
    );
  }

  void _startTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && !state.isLevelCompleted) {
        state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
      }
    });
  }

  void _initLevel(List<WordPuzzleLevel> levels, int index) {
    final level = levels[index];
    final grid = WordGridGenerator.generateGrid(
      words: level.mainKeywords,
      customMatrix: level.customGrid,
    );


    final existingSolved = state.solvedWordsPerLevel[level.id] ?? {};
    final isAlreadyCompleted = state.completedLevelIds.contains(level.id);

    state = state.copyWith(
      isLoading: false,
      levels: levels,
      currentLevelIndex: index,
      solvedWordIds: Set<int>.from(existingSolved),
      gridMatrix: grid,
      selectedGridCells: [],
      hintGridCells: {},
      currentSelectedWord: '',
      isLevelCompleted: isAlreadyCompleted,
      elapsedSeconds: 0,
      showCompletionPopup: false,
    );

    _startTimer();
  }

  void startGridSelection(int row, int col) {
    if (state.currentLevel == null || state.isLevelCompleted) return;

    final letter = state.gridMatrix[row][col];
    final cell = GridCell(row: row, col: col, letter: letter);

    state = state.copyWith(
      selectedGridCells: [cell],
      currentSelectedWord: letter,
    );
  }

  void updateGridSelection(int row, int col) {
    if (state.currentLevel == null || state.selectedGridCells.isEmpty) return;

    final cell = GridCell(
      row: row,
      col: col,
      letter: state.gridMatrix[row][col],
    );

    final selected = List<GridCell>.from(state.selectedGridCells);
    final lastCell = selected.last;

    if (lastCell == cell) return;

    // Backtracking support
    if (selected.length > 1 && selected[selected.length - 2] == cell) {
      selected.removeLast();
      final wordText = selected.map((c) => c.letter).join();
      state = state.copyWith(
        selectedGridCells: selected,
        currentSelectedWord: wordText,
      );
      return;
    }

    // Omnidirectional / Snake adjacent check
    if (lastCell.isAdjacentTo(cell) && !selected.contains(cell)) {
      selected.add(cell);
      final wordText = selected.map((c) => c.letter).join();
      state = state.copyWith(
        selectedGridCells: selected,
        currentSelectedWord: wordText,
      );
    }
  }

  void setGridSelectionPath(List<GridCell> cells) {
    if (state.currentLevel == null) return;
    final wordText = cells.map((c) => c.letter).join();
    state = state.copyWith(
      selectedGridCells: cells,
      currentSelectedWord: wordText,
    );
  }

  bool endGridSelection() {
    if (state.currentLevel == null || state.currentSelectedWord.isEmpty) {
      state = state.copyWith(
        selectedGridCells: [],
        currentSelectedWord: '',
      );
      return false;
    }

    final word = state.currentSelectedWord.toUpperCase().trim();
    final reversedWord = word.split('').reversed.join();
    final level = state.currentLevel!;

    SentenceWord? matchedWord;
    for (final sWord in level.sentenceWords) {
      if (!state.solvedWordIds.contains(sWord.id)) {
        if (sWord.text.toUpperCase() == word ||
            sWord.text.toUpperCase() == reversedWord) {
          matchedWord = sWord;
          break;
        }
      }
    }

    if (matchedWord != null) {
      final updatedSolved = Set<int>.from(state.solvedWordIds)
        ..add(matchedWord.id);
      final allSolved = updatedSolved.length == level.sentenceWords.length;
      final newCoins = state.coins + 15; // Earn +15 Coins per word found!
      final newGems = allSolved ? state.gems + level.knowledge.rewardGems : state.gems;

      final newSolvedMap = Map<int, Set<int>>.from(state.solvedWordsPerLevel);
      newSolvedMap[level.id] = updatedSolved;

      final newCompleted = Set<int>.from(state.completedLevelIds);
      if (allSolved) {
        newCompleted.add(level.id);
        _sessionTimer?.cancel();
      }

      state = state.copyWith(
        solvedWordIds: updatedSolved,
        solvedWordsPerLevel: newSolvedMap,
        completedLevelIds: newCompleted,
        selectedGridCells: [],
        currentSelectedWord: '',
        coins: newCoins,
        gems: newGems,
        isLevelCompleted: allSolved,
        showCompletionPopup: allSolved,
        flyingWord: matchedWord.text,
        flyingWordTargetId: matchedWord.id,
      );
      _persistProgress();

      // Supabase Bulut Senkronizasyonu (Arka planda)
      SupabasePuzzleService.instance.saveUserLevelProgress(
        levelId: level.id,
        categoryName: level.category,
        isCompleted: allSolved,
        solvedWordIds: updatedSolved,
        timeSpentSeconds: state.elapsedSeconds,
        coinsEarned: newCoins,
        gemsEarned: newGems,
      );

      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          state = state.copyWith(clearFlying: true);
        }
      });
      return true;
    } else {
      state = state.copyWith(
        selectedGridCells: [],
        currentSelectedWord: '',
      );
      return false;
    }
  }


  void triggerHint() {
    if (state.currentLevel == null || state.isLevelCompleted) return;

    final level = state.currentLevel!;
    final unsolvedWords = level.sentenceWords
        .where((w) => !state.solvedWordIds.contains(w.id))
        .toList();

    if (unsolvedWords.isEmpty) return;

    final targetWord = unsolvedWords.first;
    if (targetWord.type == SentenceWordType.auxiliary) {
      final updatedSolved = Set<int>.from(state.solvedWordIds)..add(targetWord.id);
      final allSolved = updatedSolved.length == level.sentenceWords.length;
      final newCoins = state.coins + 10;
      final newGems = allSolved ? state.gems + level.knowledge.rewardGems : state.gems;

      final newSolvedMap = Map<int, Set<int>>.from(state.solvedWordsPerLevel);
      newSolvedMap[level.id] = updatedSolved;

      final newCompleted = Set<int>.from(state.completedLevelIds);
      if (allSolved) {
        newCompleted.add(level.id);
        _sessionTimer?.cancel();
      }

      state = state.copyWith(
        solvedWordIds: updatedSolved,
        solvedWordsPerLevel: newSolvedMap,
        completedLevelIds: newCompleted,
        coins: newCoins,
        gems: newGems,
        isLevelCompleted: allSolved,
        showCompletionPopup: allSolved,
        hintMessage: "İpucu: '${targetWord.text}' bağlacı açıldı! 💡",
      );
    } else {
      final firstLetter = targetWord.text[0];
      final newHintCells = Set<GridCell>.from(state.hintGridCells);

      for (int r = 0; r < state.gridMatrix.length; r++) {
        for (int c = 0; c < state.gridMatrix[0].length; c++) {
          if (state.gridMatrix[r][c] == firstLetter) {
            newHintCells.add(GridCell(row: r, col: c, letter: firstLetter));
            break;
          }
        }
      }

      state = state.copyWith(
        hintGridCells: newHintCells,
        hintMessage:
            "İpucu: Aranan kelime '${targetWord.text[0]}' harfi ile başlıyor! 💡",
      );
    }

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        state = state.copyWith(clearHintMessage: true);
      }
    });
  }

  void openAuxiliaryWordModal(SentenceWord word) {
    state = state.copyWith(activeAuxiliaryWord: word);
  }

  void closeAuxiliaryWordModal() {
    state = state.copyWith(clearActiveAuxiliary: true);
  }

  bool submitAuxiliaryWordGuess(int wordId, String guess) {
    if (state.currentLevel == null) return false;

    final level = state.currentLevel!;
    final targetWord = level.sentenceWords.firstWhere((w) => w.id == wordId);

    if (targetWord.text.toUpperCase().trim() == guess.toUpperCase().trim()) {
      final updatedSolved = Set<int>.from(state.solvedWordIds)..add(wordId);
      final allSolved = updatedSolved.length == level.sentenceWords.length;
      final newCoins = state.coins + 15;
      final newGems = allSolved ? state.gems + level.knowledge.rewardGems : state.gems;

      final newSolvedMap = Map<int, Set<int>>.from(state.solvedWordsPerLevel);
      newSolvedMap[level.id] = updatedSolved;

      final newCompleted = Set<int>.from(state.completedLevelIds);
      if (allSolved) {
        newCompleted.add(level.id);
        _sessionTimer?.cancel();
      }

      state = state.copyWith(
        solvedWordIds: updatedSolved,
        solvedWordsPerLevel: newSolvedMap,
        completedLevelIds: newCompleted,
        coins: newCoins,
        gems: newGems,
        isLevelCompleted: allSolved,
        showCompletionPopup: allSolved,
        clearActiveAuxiliary: true,
      );
      _persistProgress();

      // Supabase Bulut Senkronizasyonu (Arka planda)
      SupabasePuzzleService.instance.saveUserLevelProgress(
        levelId: level.id,
        categoryName: level.category,
        isCompleted: allSolved,
        solvedWordIds: updatedSolved,
        timeSpentSeconds: state.elapsedSeconds,
        coinsEarned: newCoins,
        gemsEarned: newGems,
      );

      return true;
    }
    return false;
  }

  void selectCategory(String categoryName) {
    if (state.levels.isEmpty) return;

    // Find all level indices matching categoryName
    final matchingIndices = <int>[];
    for (int i = 0; i < state.levels.length; i++) {
      if (state.levels[i].category == categoryName) {
        matchingIndices.add(i);
      }
    }

    if (matchingIndices.isEmpty) return;

    // Find first uncompleted level in this category
    int? uncompletedIndex;
    for (final index in matchingIndices) {
      final lvlId = state.levels[index].id;
      if (!state.completedLevelIds.contains(lvlId)) {
        uncompletedIndex = index;
        break;
      }
    }

    int targetIndex;
    if (uncompletedIndex != null) {
      targetIndex = uncompletedIndex;
    } else {
      // All levels in this category were completed before!
      // Reset the first level so the player can play/replay it cleanly!
      targetIndex = matchingIndices.first;
      final lvlId = state.levels[targetIndex].id;
      final newSolvedMap = Map<int, Set<int>>.from(state.solvedWordsPerLevel)..remove(lvlId);
      final newCompleted = Set<int>.from(state.completedLevelIds)..remove(lvlId);
      state = state.copyWith(
        solvedWordsPerLevel: newSolvedMap,
        completedLevelIds: newCompleted,
        solvedWordIds: {},
        isLevelCompleted: false,
      );
      _persistProgress();
    }

    state = state.copyWith(selectedCategory: categoryName);
    _initLevel(state.levels, targetIndex);
  }

  void openCategorySelector() {
    state = state.copyWith(clearSelectedCategory: true);
  }

  void replayLevel() {
    if (state.levels.isNotEmpty) {
      final level = state.levels[state.currentLevelIndex];
      final newSolvedMap = Map<int, Set<int>>.from(state.solvedWordsPerLevel)..remove(level.id);
      final newCompleted = Set<int>.from(state.completedLevelIds)..remove(level.id);
      state = state.copyWith(
        solvedWordsPerLevel: newSolvedMap,
        completedLevelIds: newCompleted,
        solvedWordIds: {},
        isLevelCompleted: false,
        showCompletionPopup: false,
      );
      _persistProgress();
      _initLevel(state.levels, state.currentLevelIndex);
    }
  }

  void resetCurrentLevel() {
    replayLevel();
  }

  void nextLevel() {
    if (state.selectedCategory != null) {
      final matchingIndices = <int>[];
      for (int i = 0; i < state.levels.length; i++) {
        if (state.levels[i].category == state.selectedCategory) {
          matchingIndices.add(i);
        }
      }
      final currentSubIndex = matchingIndices.indexOf(state.currentLevelIndex);
      if (currentSubIndex != -1 && currentSubIndex + 1 < matchingIndices.length) {
        _initLevel(state.levels, matchingIndices[currentSubIndex + 1]);
        return;
      }
    }

    if (state.currentLevelIndex + 1 < state.levels.length) {
      _initLevel(state.levels, state.currentLevelIndex + 1);
    } else {
      _initLevel(state.levels, 0);
    }
  }

  void closeCompletionPopup() {
    state = state.copyWith(showCompletionPopup: false);
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }
}

final wordWheelProvider =
    StateNotifierProvider<WordWheelNotifier, WordWheelState>((ref) {
  return WordWheelNotifier();
});
