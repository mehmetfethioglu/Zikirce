import 'package:flutter/foundation.dart';

enum WordDirection { horizontal, vertical, diagonal }

@immutable
class QuotePack {
  const QuotePack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.authorGroup,
    required this.price,
    required this.iconName,
    required this.accentHex,
  });

  factory QuotePack.fromJson(Map<String, dynamic> json) {
    return QuotePack(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      authorGroup: (json['authorGroup'] as String?) ?? '',
      price: (json['price'] as int?) ?? 0,
      iconName: (json['iconName'] as String?) ?? 'menu_book',
      accentHex: (json['accentHex'] as String?) ?? '#2A6B5C',
    );
  }

  final String id;
  final String title;
  final String subtitle;
  final String authorGroup;
  final int price;
  final String iconName;
  final String accentHex;
}

@immutable
class QuoteSegment {
  const QuoteSegment.text(this.text) : wordIndex = null;
  const QuoteSegment.placeholder(this.wordIndex) : text = null;

  final String? text;
  final int? wordIndex;

  bool get isPlaceholder => wordIndex != null;
}

@immutable
class PlacedWord {
  const PlacedWord({
    this.index = 0,
    required this.word,
    required this.display,
    String? surface,
    required this.clue,
    required this.row,
    required this.col,
    int? dRow,
    int? dCol,
    this.direction = WordDirection.horizontal,
  })  : surface = surface ?? display,
        dRow = dRow ?? (direction == WordDirection.vertical ? 1 : 0),
        dCol = dCol ?? (direction == WordDirection.vertical ? 0 : 1);

  factory PlacedWord.fromJson(Map<String, dynamic> json) {
    final dirStr = json['dir'] as String? ?? 'H';
    final dRow = json['dRow'] as int?;
    final dCol = json['dCol'] as int?;
    final WordDirection direction;
    if (dRow != null && dCol != null) {
      if (dRow != 0 && dCol != 0) {
        direction = WordDirection.diagonal;
      } else if (dRow != 0) {
        direction = WordDirection.vertical;
      } else {
        direction = WordDirection.horizontal;
      }
    } else {
      direction = dirStr == 'V'
          ? WordDirection.vertical
          : WordDirection.horizontal;
    }

    final display = json['display'] as String;
    return PlacedWord(
      index: (json['index'] as int?) ?? 0,
      word: json['word'] as String,
      display: display,
      surface: (json['surface'] as String?) ?? display,
      clue: json['clue'] as String,
      row: json['row'] as int,
      col: json['col'] as int,
      dRow: dRow,
      dCol: dCol,
      direction: direction,
    );
  }

  final int index;
  final String word;
  final String display;
  final String surface;
  final String clue;
  final int row;
  final int col;
  final int dRow;
  final int dCol;
  final WordDirection direction;

  List<(int, int)> get cells => List.generate(
        word.length,
        (i) => (row + i * dRow, col + i * dCol),
      );

  bool containsCell(int r, int c) {
    for (var i = 0; i < word.length; i++) {
      if (row + i * dRow == r && col + i * dCol == c) return true;
    }
    return false;
  }
}

@immutable
class ChapterInfo {
  const ChapterInfo({
    required this.tier,
    required this.title,
    required this.subtitle,
  });

  factory ChapterInfo.fromJson(Map<String, dynamic> json) {
    return ChapterInfo(
      tier: json['tier'] as int,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
    );
  }

  final int tier;
  final String title;
  final String subtitle;
}

@immutable
class PuzzleLevel {
  PuzzleLevel({
    required this.id,
    this.packId = 'pack_mecelle',
    required this.tier,
    this.author = 'Anonim',
    this.source = '',
    this.template = '',
    required this.letters,
    required this.rows,
    required this.cols,
    this.gridRows = const [],
    required this.words,
  }) : cellMap = _buildCellMap(words, gridRows);

  factory PuzzleLevel.fromJson(Map<String, dynamic> json) {
    final rawWords = (json['words'] as List<dynamic>)
        .map((e) => PlacedWord.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final rawLetters = (json['letters'] as List<dynamic>?)?.cast<String>() ??
        (rawWords.isNotEmpty
            ? rawWords.first.word.split('')
            : const <String>[]);
    final rawGridRows =
        (json['gridRows'] as List<dynamic>?)?.cast<String>() ?? const <String>[];
    return PuzzleLevel(
      id: json['id'] as int,
      packId: (json['packId'] as String?) ?? 'pack_mecelle',
      tier: json['tier'] as int,
      author: (json['author'] as String?) ?? 'Anonim',
      source: (json['source'] as String?) ?? '',
      template: (json['template'] as String?) ?? '',
      letters: List<String>.unmodifiable(rawLetters),
      rows: json['rows'] as int,
      cols: json['cols'] as int,
      gridRows: List<String>.unmodifiable(rawGridRows),
      words: List<PlacedWord>.unmodifiable(rawWords),
    );
  }

  static final RegExp _placeholderRegex = RegExp(r'\{(\d+)\}');

  final int id;
  final String packId;
  final int tier;
  final String author;
  final String source;
  final String template;
  final List<String> letters;
  final int rows;
  final int cols;
  final List<String> gridRows;
  final List<PlacedWord> words;
  final Map<(int, int), String> cellMap;

  static Map<(int, int), String> _buildCellMap(
    List<PlacedWord> words,
    List<String> gridRows,
  ) {
    final map = <(int, int), String>{};
    if (gridRows.isNotEmpty) {
      for (var r = 0; r < gridRows.length; r++) {
        final rowStr = gridRows[r];
        for (var c = 0; c < rowStr.length; c++) {
          map[(r, c)] = rowStr[c];
        }
      }
    }
    for (final placed in words) {
      final cells = placed.cells;
      for (var i = 0; i < placed.word.length; i++) {
        map[cells[i]] = placed.word[i];
      }
    }
    return Map<(int, int), String>.unmodifiable(map);
  }

  String letterAt(int r, int c) {
    if (r >= 0 && r < gridRows.length) {
      final rowStr = gridRows[r];
      if (c >= 0 && c < rowStr.length) return rowStr[c];
    }
    return cellMap[(r, c)] ?? '';
  }

  List<PlacedWord> wordsAtCell(int row, int col) {
    return words.where((w) => w.containsCell(row, col)).toList(growable: false);
  }

  PlacedWord? wordByIndex(int wordIndex) {
    for (final w in words) {
      if (w.index == wordIndex) return w;
    }
    if (wordIndex >= 0 && wordIndex < words.length) return words[wordIndex];
    return null;
  }

  List<QuoteSegment> parseTemplateSegments() {
    if (template.isEmpty) {
      return [
        QuoteSegment.text(words.map((w) => w.display).join(' • ')),
      ];
    }
    final segments = <QuoteSegment>[];
    var cursor = 0;
    for (final match in _placeholderRegex.allMatches(template)) {
      if (match.start > cursor) {
        segments.add(QuoteSegment.text(template.substring(cursor, match.start)));
      }
      final idx = int.tryParse(match.group(1) ?? '');
      if (idx != null) {
        segments.add(QuoteSegment.placeholder(idx));
      }
      cursor = match.end;
    }
    if (cursor < template.length) {
      segments.add(QuoteSegment.text(template.substring(cursor)));
    }
    return List<QuoteSegment>.unmodifiable(segments);
  }

  String renderFullSentence() {
    if (template.isEmpty) {
      return words.map((w) => w.display).join(' • ');
    }
    return template.replaceAllMapped(_placeholderRegex, (match) {
      final idx = int.tryParse(match.group(1) ?? '');
      if (idx == null) return '';
      return wordByIndex(idx)?.surface ?? '';
    });
  }
}
