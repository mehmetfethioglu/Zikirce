import 'dart:convert';

class KnowledgeReward {
  final String title;
  final String description;
  final String mascotId;
  final String category;
  final int rewardCoins;
  final int rewardGems;

  KnowledgeReward({
    required this.title,
    required this.description,
    required this.mascotId,
    required this.category,
    required this.rewardCoins,
    required this.rewardGems,
  });

  factory KnowledgeReward.fromJson(Map<String, dynamic> json) {
    return KnowledgeReward(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      mascotId: json['mascot_id'] ?? '',
      category: json['category'] ?? '',
      rewardCoins: (json['reward_coins'] as num?)?.toInt() ?? 100,
      rewardGems: (json['reward_gems'] as num?)?.toInt() ?? 10,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'mascot_id': mascotId,
        'category': category,
        'reward_coins': rewardCoins,
        'reward_gems': rewardGems,
      };
}

enum SentenceWordType { mainKeyword, auxiliary }

class SentenceWord {
  final int id;
  final String text;
  final SentenceWordType type;
  final bool isSolved;

  SentenceWord({
    required this.id,
    required this.text,
    required this.type,
    this.isSolved = false,
  });

  SentenceWord copyWith({bool? isSolved}) {
    return SentenceWord(
      id: id,
      text: text,
      type: type,
      isSolved: isSolved ?? this.isSolved,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'word': text,
        'type': type == SentenceWordType.auxiliary ? 'auxiliary' : 'main',
      };

  factory SentenceWord.fromJson(Map<String, dynamic> json, int id) {
    final typeStr = json['type'] as String? ?? 'main';
    return SentenceWord(
      id: (json['id'] as num?)?.toInt() ?? id,
      text: (json['word'] as String? ?? '').toUpperCase().trim(),
      type: typeStr == 'auxiliary'
          ? SentenceWordType.auxiliary
          : SentenceWordType.mainKeyword,
      isSolved: false,
    );
  }
}

class WordPuzzleLevel {
  final int id;
  final String category;
  final String fullSentence;
  final List<SentenceWord> sentenceWords;
  final KnowledgeReward knowledge;
  final List<List<String>>? customGrid;

  WordPuzzleLevel({
    required this.id,
    required this.category,
    required this.fullSentence,
    required this.sentenceWords,
    required this.knowledge,
    this.customGrid,
  });

  List<String> get mainKeywords => sentenceWords
      .where((w) => w.type == SentenceWordType.mainKeyword)
      .map((w) => w.text)
      .toList();

  List<String> get auxiliaryWords => sentenceWords
      .where((w) => w.type == SentenceWordType.auxiliary)
      .map((w) => w.text)
      .toList();

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'category_name': category,
        'full_sentence': fullSentence,
        'sentence_words': sentenceWords.map((w) => w.toJson()).toList(),
        'knowledge': knowledge.toJson(),
        if (customGrid != null) 'grid_matrix': customGrid,
      };

  factory WordPuzzleLevel.fromJson(Map<String, dynamic> json) {
    dynamic rawWords = json['sentence_words'];
    if (rawWords is String) {
      try {
        rawWords = jsonDecode(rawWords);
      } catch (_) {}
    }
    final wordsList = rawWords is List ? rawWords : <dynamic>[];
    final words = <SentenceWord>[];
    for (int i = 0; i < wordsList.length; i++) {
      final item = wordsList[i];
      final wordJson = item is Map<String, dynamic>
          ? item
          : (item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{});
      words.add(SentenceWord.fromJson(wordJson, i));
    }

    dynamic rawGrid = json['grid_matrix'] ?? json['custom_grid'];
    if (rawGrid is String) {
      try {
        rawGrid = jsonDecode(rawGrid);
      } catch (_) {}
    }
    List<List<String>>? grid;
    if (rawGrid != null && rawGrid is List) {
      grid = rawGrid
          .map((row) => (row as List<dynamic>)
              .map((e) => e.toString().toUpperCase())
              .toList())
          .toList();
    }

    final cat = json['category_name'] as String? ??
        json['category'] as String? ??
        'Türk Atasözleri';

    dynamic rawKnowledge = json['knowledge'];
    if (rawKnowledge is String) {
      try {
        rawKnowledge = jsonDecode(rawKnowledge);
      } catch (_) {}
    }
    final knowledgeJson = rawKnowledge is Map
        ? Map<String, dynamic>.from(rawKnowledge)
        : <String, dynamic>{};

    return WordPuzzleLevel(
      id: (json['id'] as num?)?.toInt() ?? 1,
      category: cat,
      fullSentence: json['full_sentence'] as String? ?? '',
      sentenceWords: words,
      knowledge: KnowledgeReward.fromJson(knowledgeJson),
      customGrid: grid,
    );
  }
}
