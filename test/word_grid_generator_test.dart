import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/features/word_wheel/services/word_grid_generator.dart';

void main() {
  group('WordGridGenerator Dynamic Sizing & Placement Tests', () {
    test('calculateDimensions should dynamically size based on longest word', () {
      final shortDims = WordGridGenerator.calculateDimensions(
        words: ['KISA', 'SÖZ', 'AKIL'],
      );
      expect(shortDims.cols, 7);
      expect(shortDims.rows, 6);

      final longDims = WordGridGenerator.calculateDimensions(
        words: ['AYAĞINI', 'YORGANINA', 'GÖRE', 'UZAT', 'DENK'],
      );
      expect(longDims.cols, greaterThanOrEqualTo(9));
      expect(longDims.rows, greaterThanOrEqualTo(7));
    });

    test('Level 21 words including 9-letter YORGANINA are 100% placed', () {
      final words = ['AYAĞINI', 'YORGANINA', 'GÖRE', 'UZAT', 'DENK'];

      // Generate 20 random instances to stress test the placement algorithm
      for (int seed = 0; seed < 20; seed++) {
        final grid = WordGridGenerator.generateGrid(words: words);
        final rows = grid.length;
        final cols = grid[0].length;

        expect(cols, greaterThanOrEqualTo(9), reason: 'Columns must fit 9-letter word');

        // Verify each target word can be found in the grid in 8 directions
        for (final word in words) {
          final found = _isWordInGrid(grid, word, rows, cols);
          expect(found, isTrue, reason: 'Word "$word" must be placed in grid in iteration $seed');
        }
      }
    });

    test('All 25 levels from words_tr.json generate 100% complete grids', () {
      final file = File('assets/data/words_tr.json');
      if (!file.existsSync()) return;

      final content = file.readAsStringSync();
      final data = jsonDecode(content) as Map<String, dynamic>;
      final levels = data['levels'] as List<dynamic>;

      for (final lvl in levels) {
        final levelId = lvl['id'];
        final sentenceWords = lvl['sentence_words'] as List<dynamic>;
        final mainWords = sentenceWords
            .where((w) => w['type'] == 'main')
            .map((w) => w['word'].toString())
            .toList();

        final grid = WordGridGenerator.generateGrid(words: mainWords);
        final rows = grid.length;
        final cols = grid[0].length;

        for (final word in mainWords) {
          final found = _isWordInGrid(grid, word, rows, cols);
          expect(
            found,
            isTrue,
            reason: 'Level $levelId word "$word" must be placed in generated ${cols}x$rows grid',
          );
        }
      }
    });
  });
}

bool _isWordInGrid(List<List<String>> grid, String word, int rows, int cols) {
  const dr = [0, 0, 1, -1, 1, 1, -1, -1];
  const dc = [1, -1, 0, 0, 1, -1, 1, -1];

  final cleanWord = word.toUpperCase().replaceAll(' ', '').trim();
  final len = cleanWord.length;

  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      if (grid[r][c] != cleanWord[0]) continue;

      for (int dir = 0; dir < 8; dir++) {
        final endR = r + dr[dir] * (len - 1);
        final endC = c + dc[dir] * (len - 1);

        if (endR < 0 || endR >= rows || endC < 0 || endC >= cols) continue;

        bool match = true;
        for (int i = 0; i < len; i++) {
          if (grid[r + dr[dir] * i][c + dc[dir] * i] != cleanWord[i]) {
            match = false;
            break;
          }
        }

        if (match) return true;
      }
    }
  }

  return false;
}
