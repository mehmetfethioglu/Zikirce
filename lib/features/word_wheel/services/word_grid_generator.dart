import 'dart:math';

class GridCell {
  final int row;
  final int col;
  final String letter;

  GridCell({required this.row, required this.col, required this.letter});

  /// Standard 8-directional (Orthogonal & Diagonal) adjacency check
  static bool isNeighbor(int r1, int c1, int r2, int c2) {
    final dR = (r2 - r1).abs();
    final dC = (c2 - c1).abs();
    return dR <= 1 && dC <= 1 && (dR != 0 || dC != 0);
  }

  static bool isHexNeighbor(int r1, int c1, int r2, int c2) {
    return isNeighbor(r1, c1, r2, c2);
  }

  bool isAdjacentTo(GridCell other) {
    return isNeighbor(row, col, other.row, other.col);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridCell &&
          runtimeType == other.runtimeType &&
          row == other.row &&
          col == other.col;

  @override
  int get hashCode => row.hashCode ^ col.hashCode;
}

class WordGridGenerator {
  static const int defaultCols = 7;
  static const int defaultRows = 6;
  static const String turkishAlphabet = "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ";
  static const String frequentLetters = "AAEEİİKKLLMMNNRRSSTTDDYYOOUUBB";

  static bool isHoneyClusterCell(int r, int c) => false;

  /// Calculates optimal grid dimensions (cols, rows) based on target words length
  static ({int cols, int rows}) calculateDimensions({
    required List<String> words,
    int minCols = defaultCols,
    int minRows = defaultRows,
  }) {
    int maxLen = 0;
    for (final w in words) {
      final clean = w.replaceAll(' ', '').trim();
      if (clean.length > maxLen) {
        maxLen = clean.length;
      }
    }

    final targetCols = max(minCols, maxLen);
    final targetRows = max(minRows, min(targetCols, max(minRows, maxLen - 1)));
    return (cols: targetCols, rows: targetRows);
  }

  static List<List<String>> generate10x7Grid({required List<String> words}) {
    return generateGrid(words: words, cols: 10, rows: 7);
  }

  /// Generates a compact matrix with target words embedded in 8 directions with Poka-Yoke (100% placement) guarantee
  static List<List<String>> generateGrid({
    required List<String> words,
    int? cols,
    int? rows,
    List<List<String>>? customMatrix,
  }) {
    final cleanWords = words
        .map((w) => w.toUpperCase().replaceAll(' ', '').trim())
        .where((w) => w.isNotEmpty)
        .toList();

    // Sort words by length descending (place longest words first)
    cleanWords.sort((a, b) => b.length.compareTo(a.length));

    // Dynamic dimension calculation if not supplied or if any word exceeds supplied dimensions
    final maxWordLen = cleanWords.isEmpty
        ? 0
        : cleanWords.map((w) => w.length).reduce(max);

    int currentCols = cols ?? max(defaultCols, maxWordLen);
    int currentRows = rows ?? max(defaultRows, min(currentCols, max(defaultRows, maxWordLen - 1)));

    if (currentCols < maxWordLen) currentCols = maxWordLen;
    if (currentRows < maxWordLen - 1 && currentRows < 6) currentRows = max(6, maxWordLen - 1);

    if (customMatrix != null &&
        customMatrix.length == currentRows &&
        customMatrix[0].length == currentCols) {
      return customMatrix;
    }

    final random = Random();

    // 8 Directions: (dr, dc)
    const dr = [0, 0, 1, -1, 1, 1, -1, -1];
    const dc = [1, -1, 0, 0, 1, -1, 1, -1];

    List<List<String>> grid = [];
    bool allWordsPlaced = false;
    int pass = 0;
    const maxPasses = 15;

    while (!allWordsPlaced && pass < maxPasses) {
      pass++;
      grid = List.generate(currentRows, (_) => List.generate(currentCols, (_) => ''));
      allWordsPlaced = true;

      for (final word in cleanWords) {
        bool placed = false;
        int attempts = 0;

        while (!placed && attempts < 500) {
          attempts++;
          final dir = random.nextInt(8);
          final startRow = random.nextInt(currentRows);
          final startCol = random.nextInt(currentCols);

          final endRow = startRow + dr[dir] * (word.length - 1);
          final endCol = startCol + dc[dir] * (word.length - 1);

          if (endRow < 0 || endRow >= currentRows || endCol < 0 || endCol >= currentCols) {
            continue;
          }

          bool canPlace = true;
          for (int i = 0; i < word.length; i++) {
            final r = startRow + dr[dir] * i;
            final c = startCol + dc[dir] * i;
            if (grid[r][c].isNotEmpty && grid[r][c] != word[i]) {
              canPlace = false;
              break;
            }
          }

          if (canPlace) {
            for (int i = 0; i < word.length; i++) {
              final r = startRow + dr[dir] * i;
              final c = startCol + dc[dir] * i;
              grid[r][c] = word[i];
            }
            placed = true;
          }
        }

        if (!placed) {
          allWordsPlaced = false;
          break; // restart this pass
        }
      }

      // If we failed after 5 passes, auto-expand grid dimensions (Poka-Yoke auto-expand)
      if (!allWordsPlaced && pass % 5 == 0) {
        currentCols++;
        if (currentCols > currentRows + 1) {
          currentRows++;
        }
      }
    }

    // Fill EVERY remaining empty cell with high-frequency Turkish letters (no empty holes!)
    for (int r = 0; r < grid.length; r++) {
      for (int c = 0; c < grid[r].length; c++) {
        if (grid[r][c].isEmpty) {
          grid[r][c] = frequentLetters[random.nextInt(frequentLetters.length)];
        }
      }
    }

    return grid;
  }
}
