import 'dart:math';

import '../models/multi_quote_session.dart';
import '../models/puzzle_level.dart';

/// Dynamically selects 3–6 verbatim Risale-i Nur quotes from a book and lays out
/// their unique dictionary words onto an intersecting Letter Matrix board.
class SessionBoardGenerator {
  const SessionBoardGenerator();

  static const String _turkishFillPool =
      'AAABCCÇDEEEEFGĞHIIİİİKKLLMMNNNOÖPRRRSŞTTUUÜVYYZ';

  static const List<(int, int)> _compassDirs = [
    (0, 1),   // E
    (1, 0),   // S
    (1, 1),   // SE
    (-1, 1),  // NE
    (0, -1),  // W
    (-1, 0),  // N
    (1, -1),  // SW
    (-1, -1), // NW
  ];

  MultiQuoteSession generate({
    required QuotePack pack,
    required List<PuzzleLevel> bookQuotes,
    required Set<int> completedQuoteIds,
    int quoteCount = 4,
    int maxUniqueWords = 16,
    int? anchorQuoteId,
    int? seed,
  }) {
    if (bookQuotes.isEmpty) {
      throw StateError('No quotes available for pack ${pack.id}');
    }
    final clampedCount = quoteCount.clamp(1, 6);
    final effectiveCount = min(clampedCount, bookQuotes.length);
    final rng = Random(seed ?? DateTime.now().microsecondsSinceEpoch);

    final selectedQuotes = _pickSessionQuotes(
      bookQuotes: bookQuotes,
      completedQuoteIds: completedQuoteIds,
      count: effectiveCount,
      maxUniqueWords: maxUniqueWords,
      anchorQuoteId: anchorQuoteId,
      rng: rng,
    );

    final uniqueWords = <String, PlacedWord>{};
    final wordToQuoteIds = <String, List<int>>{};
    final slots = <SessionQuoteSlot>[];

    for (final quote in selectedQuotes) {
      final keys = <String>[];
      for (final w in quote.words) {
        keys.add(w.word);
        uniqueWords.putIfAbsent(w.word, () => w);
        (wordToQuoteIds[w.word] ??= []).add(quote.id);
      }
      slots.add(SessionQuoteSlot(quote: quote, targetWordKeys: keys));
    }

    final targets = uniqueWords.values.toList(growable: false);
    final (rows, cols, gridRows, placedWords) = _buildGrid(targets, rng);

    final boardLevel = PuzzleLevel(
      id: selectedQuotes.first.id,
      packId: pack.id,
      tier: 2,
      author: 'Bediüzzaman Said Nursî',
      source: pack.title,
      template: selectedQuotes.first.template,
      letters: const [],
      rows: rows,
      cols: cols,
      gridRows: gridRows,
      words: placedWords,
    );

    final durationSeconds = switch (effectiveCount) {
      <= 1 => 60,
      2 => 70,
      3 => 75,
      4 => 95,
      5 => 115,
      _ => 135,
    };

    return MultiQuoteSession(
      pack: pack,
      quotes: List<SessionQuoteSlot>.unmodifiable(slots),
      boardLevel: boardLevel,
      wordToQuoteIds: {
        for (final e in wordToQuoteIds.entries)
          e.key: List<int>.unmodifiable(e.value),
      },
      durationSeconds: durationSeconds,
    );
  }

  List<PuzzleLevel> _pickSessionQuotes({
    required List<PuzzleLevel> bookQuotes,
    required Set<int> completedQuoteIds,
    required int count,
    required int maxUniqueWords,
    required int? anchorQuoteId,
    required Random rng,
  }) {
    final chosen = <PuzzleLevel>[];
    final seenIds = <int>{};
    final usedWords = <String>{};

    if (anchorQuoteId != null) {
      for (final q in bookQuotes) {
        if (q.id == anchorQuoteId) {
          chosen.add(q);
          seenIds.add(q.id);
          for (final w in q.words) {
            usedWords.add(w.word);
          }
          break;
        }
      }
    }

    final uncompleted = bookQuotes
        .where((q) => !completedQuoteIds.contains(q.id) && !seenIds.contains(q.id))
        .toList()
      ..shuffle(rng);
    final completed = bookQuotes
        .where((q) => completedQuoteIds.contains(q.id) && !seenIds.contains(q.id))
        .toList()
      ..shuffle(rng);

    final pool = [...uncompleted, ...completed];
    while (chosen.length < count && pool.isNotEmpty) {
      final scanLimit = min(24, pool.length);
      var bestIdx = 0;
      var bestScore = -1000;
      for (var i = 0; i < scanLimit; i++) {
        final cand = pool[i];
        final newWords =
            cand.words.where((w) => !usedWords.contains(w.word)).length;
        final totalIfAdded = usedWords.length + newWords;
        // Favor up to maxUniqueWords unique board words across session quotes
        var score = newWords * 10;
        if (totalIfAdded > maxUniqueWords) {
          score -= (totalIfAdded - maxUniqueWords) * 14;
        }
        if (score > bestScore) {
          bestScore = score;
          bestIdx = i;
        }
      }
      final picked = pool.removeAt(bestIdx);
      chosen.add(picked);
      for (final w in picked.words) {
        usedWords.add(w.word);
      }
    }
    return chosen;
  }

  (int, int, List<String>, List<PlacedWord>) _buildGrid(
    List<PlacedWord> uniqueTargets,
    Random rng,
  ) {
    final maxLen = uniqueTargets.fold<int>(
      4,
      (prev, w) => max(prev, w.word.length),
    );
    var size = switch (uniqueTargets.length) {
      <= 8 => 8,
      <= 12 => 9,
      _ => 10,
    };
    if (maxLen > size) size = maxLen;

    final ordered = List<PlacedWord>.from(uniqueTargets)
      ..sort((a, b) => b.word.length.compareTo(a.word.length));

    for (var attempt = 0; attempt < 90; attempt++) {
      if (attempt == 35 || attempt == 65) {
        size = min(12, size + 1);
      }
      final grid = List.generate(size, (_) => List<String?>.filled(size, null));
      final placed = <PlacedWord>[];
      var allPlaced = true;

      for (var idx = 0; idx < ordered.length; idx++) {
        final item = ordered[idx];
        final placement = _findBestPlacement(item.word, grid, size, rng);
        if (placement == null) {
          allPlaced = false;
          break;
        }
        final (sr, sc, dr, dc) = placement;
        for (var k = 0; k < item.word.length; k++) {
          grid[sr + k * dr][sc + k * dc] = item.word[k];
        }
        final dir = dr != 0 && dc != 0
            ? WordDirection.diagonal
            : (dr != 0 ? WordDirection.vertical : WordDirection.horizontal);
        placed.add(
          PlacedWord(
            index: idx,
            word: item.word,
            display: item.display,
            surface: item.surface,
            clue: item.clue,
            row: sr,
            col: sc,
            dRow: dr,
            dCol: dc,
            direction: dir,
          ),
        );
      }

      if (allPlaced) {
        final gridRows = List<String>.generate(size, (r) {
          final buf = StringBuffer();
          for (var c = 0; c < size; c++) {
            buf.write(
              grid[r][c] ??
                  _turkishFillPool[rng.nextInt(_turkishFillPool.length)],
            );
          }
          return buf.toString();
        });
        return (size, size, List<String>.unmodifiable(gridRows), List<PlacedWord>.unmodifiable(placed));
      }
    }

    throw StateError('Failed to generate session matrix for ${uniqueTargets.length} words.');
  }

  (int, int, int, int)? _findBestPlacement(
    String word,
    List<List<String?>> grid,
    int size,
    Random rng,
  ) {
    final wLen = word.length;
    final candidates = <(int score, int tie, int r, int c, int dr, int dc)>[];

    for (var dIdx = 0; dIdx < _compassDirs.length; dIdx++) {
      final (dr, dc) = _compassDirs[dIdx];
      // Favor forward readable directions (indices 0..3) slightly over reverse
      final forwardBonus = dIdx < 4 ? 2 : 0;
      for (var r = 0; r < size; r++) {
        final endR = r + (wLen - 1) * dr;
        if (endR < 0 || endR >= size) continue;
        for (var c = 0; c < size; c++) {
          final endC = c + (wLen - 1) * dc;
          if (endC < 0 || endC >= size) continue;

          var intersections = 0;
          var conflict = false;
          for (var k = 0; k < wLen; k++) {
            final existing = grid[r + k * dr][c + k * dc];
            if (existing != null) {
              if (existing != word[k]) {
                conflict = true;
                break;
              }
              intersections += 1;
            }
          }
          if (!conflict) {
            final score = intersections * 6 + forwardBonus;
            candidates.add((score, rng.nextInt(10000), r, c, dr, dc));
          }
        }
      }
    }

    if (candidates.isEmpty) return null;
    candidates.sort((a, b) {
      final byScore = b.$1.compareTo(a.$1);
      return byScore != 0 ? byScore : a.$2.compareTo(b.$2);
    });
    final topPool = candidates.take(min(10, candidates.length)).toList();
    final pick = topPool[rng.nextInt(topPool.length)];
    return (pick.$3, pick.$4, pick.$5, pick.$6);
  }
}
