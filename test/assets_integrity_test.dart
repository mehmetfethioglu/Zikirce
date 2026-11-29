import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/puzzle_level.dart';

void main() {
  group('Generated assets integrity', () {
    test(
        'dictionary.tsv.gz covers all 27 challenge letters and risale_corpus.json.gz has 23 clean books',
        () async {
      final dictFile = File('assets/data/dictionary.tsv.gz');
      expect(await dictFile.exists(), isTrue);

      final dictRaw = utf8.decode(gzip.decode(await dictFile.readAsBytes()));
      final nonEmpty = dictRaw.split('\n').where((l) => l.isNotEmpty).toList();
      expect(nonEmpty.length, greaterThan(35000));

      final dictKeys = <String>{};
      final tier1ByLetter = <String, int>{
        for (final ch in kDailyChallengeLetters) ch: 0,
      };
      for (final line in nonEmpty) {
        final cols = line.split('\t');
        expect(cols.length, 5);
        expect(cols[0].length, inInclusiveRange(3, 12));
        expect(cols[1].isNotEmpty, isTrue);
        expect(cols[2].isNotEmpty, isTrue);
        expect(cols[3].isNotEmpty, isTrue);
        expect(cols[4], anyOf('1', '2'));
        expect(dictKeys.add(cols[0]), isTrue,
            reason: 'Duplicate key: ${cols[0]}');

        if (cols[4] == '1' &&
            cols[0].length >= 4 &&
            cols[0].length <= 11 &&
            cols[2].length >= 8) {
          final first = cols[0][0];
          if (tier1ByLetter.containsKey(first)) {
            tier1ByLetter[first] = tier1ByLetter[first]! + 1;
          }
        }
      }

      for (final entry in tier1ByLetter.entries) {
        expect(
          entry.value,
          greaterThanOrEqualTo(15),
          reason: 'Letter ${entry.key} has insufficient Tier-1 words: ${entry.value}',
        );
      }

      final corpusFile = File('assets/data/risale_corpus.json.gz');
      expect(await corpusFile.exists(), isTrue);

      final corpusRaw =
          utf8.decode(gzip.decode(await corpusFile.readAsBytes()));
      final decoded = jsonDecode(corpusRaw) as Map<String, dynamic>;
      final packs = (decoded['packs'] as List<dynamic>)
          .map((e) => QuotePack.fromJson(e as Map<String, dynamic>))
          .toList();
      final rawQuotes = decoded['quotes'] as List<dynamic>;

      expect(packs.length, 23);
      expect(rawQuotes.length, greaterThanOrEqualTo(4000));

      final packCounts = <String, int>{for (final p in packs) p.id: 0};
      final extSuffixRegex =
          RegExp(r'\{\d+\}[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû]');

      for (final item in rawQuotes) {
        final map = item as Map<String, dynamic>;
        final packId = map['p'] as String;
        final tmpl = map['t'] as String;
        final wordsRaw = map['w'] as List<dynamic>;

        expect(packCounts.containsKey(packId), isTrue,
            reason: 'Unknown pack: $packId');
        packCounts[packId] = packCounts[packId]! + 1;
        expect(wordsRaw.length, inInclusiveRange(2, 4));
        expect(extSuffixRegex.hasMatch(tmpl), isFalse,
            reason: 'External suffix in template: $tmpl');

        final placed = <PlacedWord>[
          for (var i = 0; i < wordsRaw.length; i++)
            PlacedWord(
              index: i,
              word: (wordsRaw[i] as List<dynamic>)[0] as String,
              display: (wordsRaw[i] as List<dynamic>)[1] as String,
              surface: (wordsRaw[i] as List<dynamic>)[2] as String,
              clue: (wordsRaw[i] as List<dynamic>)[3] as String,
              row: 0,
              col: 0,
            ),
        ];

        for (final w in placed) {
          expect(dictKeys.contains(w.word), isTrue,
              reason: 'Missing dict word ${w.word}');
          expect(tmpl.contains('{${w.index}}'), isTrue,
              reason: 'Missing placeholder {${w.index}} in $tmpl');
        }

        final level = PuzzleLevel(
          id: map['i'] as int,
          packId: packId,
          tier: 1,
          author: 'Bediüzzaman Said Nursî',
          source: map['s'] as String,
          template: tmpl,
          letters: const [],
          rows: 0,
          cols: 0,
          words: placed,
        );
        final rendered = level.renderFullSentence();
        expect(rendered.contains('{'), isFalse);
        expect(rendered.contains('}'), isFalse);
        expect(rendered.contains('  '), isFalse);
        expect(
          rendered.endsWith('.') ||
              rendered.endsWith('!') ||
              rendered.endsWith('?'),
          isTrue,
        );
      }

      for (final entry in packCounts.entries) {
        expect(
          entry.value,
          greaterThanOrEqualTo(65),
          reason: 'Pack ${entry.key} has too few quotes: ${entry.value}',
        );
      }
    });
  });
}
