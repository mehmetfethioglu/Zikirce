import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/services/audio_effects_service.dart';
import 'package:lugat/features/isometric_map/domain/models/character_stats_model.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';
import 'package:lugat/features/word_wheel/services/supabase_puzzle_service.dart';
import 'package:lugat/features/word_wheel/services/word_grid_generator.dart';

class PuzzleTile {
  final int row;
  final int col;
  final String letter;
  final bool isSelected;
  final bool isSolved;
  final double worldX;
  final double worldY;

  const PuzzleTile({
    required this.row,
    required this.col,
    required this.letter,
    this.isSelected = false,
    this.isSolved = false,
    required this.worldX,
    required this.worldY,
  });

  PuzzleTile copyWith({
    bool? isSelected,
    bool? isSolved,
  }) {
    return PuzzleTile(
      row: row,
      col: col,
      letter: letter,
      isSelected: isSelected ?? this.isSelected,
      isSolved: isSolved ?? this.isSolved,
      worldX: worldX,
      worldY: worldY,
    );
  }
}

class GroundCoin {
  final String id;
  final double worldX;
  final double worldY;
  final double height;
  final int value;
  final bool isDiamond;
  final bool isCollected;

  const GroundCoin({
    required this.id,
    required this.worldX,
    required this.worldY,
    this.height = 0.5,
    this.value = 1,
    this.isDiamond = false,
    this.isCollected = false,
  });

  GroundCoin copyWith({bool? isCollected}) {
    return GroundCoin(
      id: id,
      worldX: worldX,
      worldY: worldY,
      height: height,
      value: value,
      isDiamond: isDiamond,
      isCollected: isCollected ?? this.isCollected,
    );
  }
}

class SentenceWordItem {
  final int id;
  final String text;
  final bool isSolved;

  const SentenceWordItem({
    required this.id,
    required this.text,
    this.isSolved = false,
  });

  SentenceWordItem copyWith({bool? isSolved}) {
    return SentenceWordItem(
      id: id,
      text: text,
      isSolved: isSolved ?? this.isSolved,
    );
  }
}

class ArcadePuzzleState {
  final int level;
  final String currentSentence;
  final String currentSentenceAuthor;
  final List<SentenceWordItem> sentenceWords;
  final List<List<PuzzleTile>> grid;
  final Set<String> solvedWords;
  final List<GroundCoin> groundCoins;
  final int stackedCoins;
  final int diamonds;
  final List<int> selectedCellIndices;
  final String currentSelectedText;

  // Labyrinth, Cehalet Pursuit & Progression States
  final double cehaletDistance; // Distance in meters (0 = caught)
  final bool isCehaletPursuitActive;
  final CharacterStatsModel characterStats;
  final String currentRegionId;
  final Set<String> unlockedRegionIds;
  final int completedDehlizCount;
  final bool inDehlizSession;

  const ArcadePuzzleState({
    required this.level,
    required this.currentSentence,
    this.currentSentenceAuthor = 'Kadim Kelam',
    required this.sentenceWords,
    required this.grid,
    required this.solvedWords,
    required this.groundCoins,
    required this.stackedCoins,
    this.diamonds = 10,
    required this.selectedCellIndices,
    required this.currentSelectedText,
    this.cehaletDistance = 18.0,
    this.isCehaletPursuitActive = true,
    this.characterStats = const CharacterStatsModel(),
    this.currentRegionId = 'balikligol',
    this.unlockedRegionIds = const {'balikligol'},
    this.completedDehlizCount = 0,
    this.inDehlizSession = false,
  });

  bool get isSentenceCompleted =>
      sentenceWords.isNotEmpty && sentenceWords.every((w) => w.isSolved);

  ArcadePuzzleState copyWith({
    int? level,
    String? currentSentence,
    String? currentSentenceAuthor,
    List<SentenceWordItem>? sentenceWords,
    List<List<PuzzleTile>>? grid,
    Set<String>? solvedWords,
    List<GroundCoin>? groundCoins,
    int? stackedCoins,
    int? diamonds,
    List<int>? selectedCellIndices,
    String? currentSelectedText,
    double? cehaletDistance,
    bool? isCehaletPursuitActive,
    CharacterStatsModel? characterStats,
    String? currentRegionId,
    Set<String>? unlockedRegionIds,
    int? completedDehlizCount,
    bool? inDehlizSession,
  }) {
    return ArcadePuzzleState(
      level: level ?? this.level,
      currentSentence: currentSentence ?? this.currentSentence,
      currentSentenceAuthor: currentSentenceAuthor ?? this.currentSentenceAuthor,
      sentenceWords: sentenceWords ?? this.sentenceWords,
      grid: grid ?? this.grid,
      solvedWords: solvedWords ?? this.solvedWords,
      groundCoins: groundCoins ?? this.groundCoins,
      stackedCoins: stackedCoins ?? this.stackedCoins,
      diamonds: diamonds ?? this.diamonds,
      selectedCellIndices: selectedCellIndices ?? this.selectedCellIndices,
      currentSelectedText: currentSelectedText ?? this.currentSelectedText,
      cehaletDistance: cehaletDistance ?? this.cehaletDistance,
      isCehaletPursuitActive: isCehaletPursuitActive ?? this.isCehaletPursuitActive,
      characterStats: characterStats ?? this.characterStats,
      currentRegionId: currentRegionId ?? this.currentRegionId,
      unlockedRegionIds: unlockedRegionIds ?? this.unlockedRegionIds,
      completedDehlizCount: completedDehlizCount ?? this.completedDehlizCount,
      inDehlizSession: inDehlizSession ?? this.inDehlizSession,
    );
  }
}

class ArcadePuzzleNotifier extends StateNotifier<ArcadePuzzleState> {
  static const int gridRows = 9;
  static const int gridCols = 9;
  final Random _random = Random();

  List<WordPuzzleLevel> _allLevels = [];

  ArcadePuzzleNotifier()
      : super(
          const ArcadePuzzleState(
            level: 1,
            currentSentence: '',
            sentenceWords: [],
            grid: [],
            solvedWords: {},
            groundCoins: [],
            stackedCoins: 50,
            diamonds: 15,
            selectedCellIndices: [],
            currentSelectedText: '',
          ),
        ) {
    _loadLevels();
  }

  Future<void> _loadLevels() async {
    try {
      _allLevels = await SupabasePuzzleService.instance.fetchLevels();
      _initLevel(1);
    } catch (_) {
      _initFallbackLevel(1);
    }
  }

  void _initLevel(int lvl) {
    if (_allLevels.isEmpty) {
      _initFallbackLevel(lvl);
      return;
    }

    final levelData = _allLevels[(lvl - 1) % _allLevels.length];
    final sentence = levelData.fullSentence;

    final targetWords = levelData.sentenceWords
        .map((w) => w.text)
        .where((t) => t.length >= 3 && t.length <= 8)
        .toList();

    final sentenceWordItems = <SentenceWordItem>[];
    for (int i = 0; i < levelData.sentenceWords.length; i++) {
      sentenceWordItems.add(SentenceWordItem(
        id: i,
        text: levelData.sentenceWords[i].text,
      ));
    }

    final wordsForGrid = targetWords.isNotEmpty
        ? targetWords
        : levelData.sentenceWords.map((w) => w.text).take(4).toList();

    final grid = _generate9x9Grid(wordsForGrid);

    state = state.copyWith(
      level: lvl,
      currentSentence: sentence,
      currentSentenceAuthor: 'Hikmetli Vecize',
      sentenceWords: sentenceWordItems,
      grid: grid,
      solvedWords: {},
      groundCoins: [],
      selectedCellIndices: [],
      currentSelectedText: '',
    );
  }

  void _initFallbackLevel(int lvl) {
    final sentence = 'DAMLA GÖL OLUR VE EMEK ZAYİ OLMAZ';
    final words = ['DAMLA', 'GÖL', 'OLUR', 'EMEK', 'ZAYİ', 'OLMAZ'];

    final sentenceWordItems = <SentenceWordItem>[
      const SentenceWordItem(id: 0, text: 'DAMLA'),
      const SentenceWordItem(id: 1, text: 'GÖL'),
      const SentenceWordItem(id: 2, text: 'OLUR'),
      const SentenceWordItem(id: 3, text: 'VE'),
      const SentenceWordItem(id: 4, text: 'EMEK'),
      const SentenceWordItem(id: 5, text: 'ZAYİ'),
      const SentenceWordItem(id: 6, text: 'OLMAZ'),
    ];

    final grid = _generate9x9Grid(words);

    state = state.copyWith(
      level: lvl,
      currentSentence: sentence,
      currentSentenceAuthor: 'Hikmetli Kelam',
      sentenceWords: sentenceWordItems,
      grid: grid,
      solvedWords: {},
      groundCoins: [],
      selectedCellIndices: [],
      currentSelectedText: '',
    );
  }

  bool _isHoneyClusterCell(int r, int c) {
    return WordGridGenerator.isHoneyClusterCell(r, c);
  }

  List<List<PuzzleTile>> _generate9x9Grid(List<String> targetWords) {
    final matrix = WordGridGenerator.generateGrid(
      words: targetWords,
      rows: gridRows,
      cols: gridCols,
    );

    List<List<PuzzleTile>> result = [];
    for (int r = 0; r < gridRows; r++) {
      List<PuzzleTile> row = [];
      for (int c = 0; c < gridCols; c++) {
        if (!_isHoneyClusterCell(r, c)) {
          row.add(PuzzleTile(
            row: r,
            col: c,
            letter: '',
            worldX: 0,
            worldY: 0,
          ));
          continue;
        }

        final worldX = (c - 4) * 0.76 + ((r % 2) * 0.38);
        final worldY = (r - 4) * 0.64;
        final char = matrix[r][c];

        row.add(PuzzleTile(
          row: r,
          col: c,
          letter: char,
          worldX: worldX,
          worldY: worldY,
        ));
      }
      result.add(row);
    }
    return result;
  }

  // --- CEHALET PURSUIT REAL-TIME UPDATE ---
  void updateCehaletPursuit(double deltaSeconds) {
    if (!state.isCehaletPursuitActive || state.inDehlizSession) return;

    // Cehalet approaches player at a rate influenced by player speed upgrade
    final approachSpeed = 1.35 - (state.characterStats.speedLevel - 1) * 0.08;
    final newDistance = state.cehaletDistance - (approachSpeed * deltaSeconds);

    if (newDistance <= 0.0) {
      // Cehalet catches player!
      if (state.characterStats.shieldCount > 0) {
        // Consume 1 shield
        AudioEffectsService.playWordSolvedSound();
        state = state.copyWith(
          cehaletDistance: 14.0,
          characterStats: state.characterStats.copyWith(
            shieldCount: state.characterStats.shieldCount - 1,
          ),
        );
      } else {
        // Player caught! Repel Cehalet back with penalty
        AudioEffectsService.playTileSelectSound();
        state = state.copyWith(
          cehaletDistance: 16.0,
        );
      }
    } else {
      state = state.copyWith(cehaletDistance: newDistance);
    }
  }

  // --- DEHLIZ (BUILDING) SENTENCE SESSION ---
  void enterDehlizSession() {
    AudioEffectsService.playWordSolvedSound();
    _initLevel(state.level + 1);
    state = state.copyWith(
      inDehlizSession: true,
      isCehaletPursuitActive: false,
    );
  }

  void exitDehlizSession() {
    state = state.copyWith(
      inDehlizSession: false,
      isCehaletPursuitActive: true,
    );
  }

  void completeDehlizQuote() {
    AudioEffectsService.playWordSolvedSound();
    // Grant rewards & push Cehalet back
    final hikmetPushDistance = 8.0 + (state.characterStats.lightRadiusLevel * 1.6);
    final newCehaletDist = min(25.0, state.cehaletDistance + hikmetPushDistance);

    state = state.copyWith(
      inDehlizSession: false,
      isCehaletPursuitActive: true,
      cehaletDistance: newCehaletDist,
      stackedCoins: state.stackedCoins + 35,
      diamonds: state.diamonds + 3,
      completedDehlizCount: state.completedDehlizCount + 1,
    );
  }

  // --- STAT UPGRADES & ECONOMY ---
  void addCoins(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(stackedCoins: state.stackedCoins + amount);
  }

  bool spendCoins(int amount) {
    if (amount <= 0) return false;
    if (state.stackedCoins >= amount) {
      state = state.copyWith(stackedCoins: state.stackedCoins - amount);
      return true;
    }
    return false;
  }

  void addDiamonds(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(diamonds: state.diamonds + amount);
  }

  bool upgradeStat(StatType type) {
    final stats = state.characterStats;
    switch (type) {
      case StatType.speed:
        final cost = stats.getSpeedUpgradeGoldCost();
        if (state.stackedCoins >= cost) {
          AudioEffectsService.playCoinCollectSound();
          state = state.copyWith(
            stackedCoins: state.stackedCoins - cost,
            characterStats: stats.copyWith(speedLevel: stats.speedLevel + 1),
          );
          return true;
        }
        break;
      case StatType.lightRadius:
        final cost = stats.getLightUpgradeGoldCost();
        if (state.stackedCoins >= cost) {
          AudioEffectsService.playCoinCollectSound();
          state = state.copyWith(
            stackedCoins: state.stackedCoins - cost,
            characterStats: stats.copyWith(lightRadiusLevel: stats.lightRadiusLevel + 1),
          );
          return true;
        }
        break;
      case StatType.magnetRadius:
        final cost = stats.getMagnetUpgradeGoldCost();
        if (state.stackedCoins >= cost) {
          AudioEffectsService.playCoinCollectSound();
          state = state.copyWith(
            stackedCoins: state.stackedCoins - cost,
            characterStats: stats.copyWith(magnetRadiusLevel: stats.magnetRadiusLevel + 1),
          );
          return true;
        }
        break;
      case StatType.shield:
        final cost = stats.getShieldUpgradeDiamondCost();
        if (state.diamonds >= cost) {
          AudioEffectsService.playWordSolvedSound();
          state = state.copyWith(
            diamonds: state.diamonds - cost,
            characterStats: stats.copyWith(shieldCount: stats.shieldCount + 1),
          );
          return true;
        }
        break;
    }
    return false;
  }

  // --- TURKEY MAP REGION UNLOCKING ---
  bool unlockRegion(String regionId, int diamondCost) {
    if (state.diamonds >= diamondCost) {
      AudioEffectsService.playWordSolvedSound();
      final updated = {...state.unlockedRegionIds, regionId};
      state = state.copyWith(
        diamonds: state.diamonds - diamondCost,
        unlockedRegionIds: updated,
        currentRegionId: regionId,
      );
      return true;
    }
    return false;
  }

  void switchRegion(String regionId) {
    if (state.unlockedRegionIds.contains(regionId)) {
      state = state.copyWith(currentRegionId: regionId);
    }
  }

  // --- PUZZLE INTERACTION ---
  void selectTile(int row, int col) {
    final index = row * gridCols + col;
    if (state.selectedCellIndices.contains(index)) return;

    if (state.selectedCellIndices.isNotEmpty) {
      final lastIdx = state.selectedCellIndices.last;
      final lastR = lastIdx ~/ gridCols;
      final lastC = lastIdx % gridCols;

      if (!GridCell.isHexNeighbor(lastR, lastC, row, col)) {
        return;
      }
    }

    AudioEffectsService.playTileSelectSound();

    List<int> updatedIndices = [...state.selectedCellIndices, index];
    String text = '';

    List<List<PuzzleTile>> newGrid = state.grid.map((r) => [...r]).toList();
    for (final idx in updatedIndices) {
      final r = idx ~/ gridCols;
      final c = idx % gridCols;
      text += newGrid[r][c].letter;
      newGrid[r][c] = newGrid[r][c].copyWith(isSelected: true);
    }

    state = state.copyWith(
      grid: newGrid,
      selectedCellIndices: updatedIndices,
      currentSelectedText: text,
    );

    _checkWordMatch(text, updatedIndices);
  }

  void releaseSelection() {
    if (state.selectedCellIndices.isEmpty) return;

    List<List<PuzzleTile>> newGrid = state.grid.map((r) => [...r]).toList();
    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        if (!newGrid[r][c].isSolved) {
          newGrid[r][c] = newGrid[r][c].copyWith(isSelected: false);
        }
      }
    }

    state = state.copyWith(
      grid: newGrid,
      selectedCellIndices: [],
      currentSelectedText: '',
    );
  }

  void _checkWordMatch(String text, List<int> indices) {
    for (int i = 0; i < state.sentenceWords.length; i++) {
      final wordItem = state.sentenceWords[i];
      if (!wordItem.isSolved && text == wordItem.text) {
        AudioEffectsService.playWordSolvedSound();

        final updatedSentenceWords = List<SentenceWordItem>.from(state.sentenceWords);
        updatedSentenceWords[i] = wordItem.copyWith(isSolved: true);

        final updatedSolved = {...state.solvedWords, wordItem.text};
        List<List<PuzzleTile>> newGrid = state.grid.map((r) => [...r]).toList();
        List<GroundCoin> newCoins = [...state.groundCoins];

        for (final idx in indices) {
          final r = idx ~/ gridCols;
          final c = idx % gridCols;
          newGrid[r][c] = newGrid[r][c].copyWith(isSolved: true, isSelected: false);

          for (int coinIdx = 0; coinIdx < 2; coinIdx++) {
            newCoins.add(GroundCoin(
              id: 'coin_${r}_${c}_${coinIdx}_${DateTime.now().microsecondsSinceEpoch}',
              worldX: newGrid[r][c].worldX + (_random.nextDouble() - 0.5) * 0.2,
              worldY: newGrid[r][c].worldY + (_random.nextDouble() - 0.5) * 0.2,
              height: 0.5 + _random.nextDouble() * 0.3,
              value: 1,
              isDiamond: _random.nextDouble() > 0.75,
            ));
          }
        }

        final bool allMainGridWordsSolved = updatedSentenceWords
            .where((w) => w.text.length >= 3)
            .every((w) => w.isSolved);

        if (allMainGridWordsSolved) {
          for (int k = 0; k < updatedSentenceWords.length; k++) {
            if (!updatedSentenceWords[k].isSolved) {
              updatedSentenceWords[k] = updatedSentenceWords[k].copyWith(isSolved: true);
            }
          }
        }

        state = state.copyWith(
          sentenceWords: updatedSentenceWords,
          grid: newGrid,
          solvedWords: updatedSolved,
          groundCoins: newCoins,
          selectedCellIndices: [],
          currentSelectedText: '',
        );

        if (updatedSentenceWords.every((w) => w.isSolved)) {
          completeDehlizQuote();
        }
        break;
      }
    }
  }

  int collectCoinsNear(double playerX, double playerY, double magnetRadius) {
    if (state.groundCoins.isEmpty) return 0;

    List<GroundCoin> remainingCoins = [];
    int newlyCollected = 0;
    int newlyCollectedDiamonds = 0;

    for (final coin in state.groundCoins) {
      final dx = coin.worldX - playerX;
      final dy = coin.worldY - playerY;
      final distSquared = dx * dx + dy * dy;

      if (distSquared < magnetRadius * magnetRadius) {
        if (coin.isDiamond) {
          newlyCollectedDiamonds += 1;
        } else {
          newlyCollected += coin.value;
        }
      } else {
        remainingCoins.add(coin);
      }
    }

    if (newlyCollected > 0 || newlyCollectedDiamonds > 0) {
      AudioEffectsService.playCoinCollectSound();

      state = state.copyWith(
        groundCoins: remainingCoins,
        stackedCoins: state.stackedCoins + newlyCollected,
        diamonds: state.diamonds + newlyCollectedDiamonds,
      );
    }
    return newlyCollected;
  }
}

final arcadePuzzleProvider =
    StateNotifierProvider<ArcadePuzzleNotifier, ArcadePuzzleState>((ref) {
  return ArcadePuzzleNotifier();
});
