import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/features/hikmet_kumeleri/data/sample_havzalar.dart';
import 'package:lugat/features/hikmet_kumeleri/providers/hikmet_kumeleri_provider.dart';


void main() {
  group('Hikmet Kümeleri Domain & Mechanics Tests', () {
    test('KinshipCluster matching works case-insensitively and independently of order', () {
      final cluster = SampleHavzalar.allHavzalar[0].clusters[0]; // Vahdet, Tecelli, Fenâ, Hayret

      // Exact order
      expect(cluster.matchesSelection(['VAHDET', 'TECELLİ', 'FENÂ', 'HAYRET']), isTrue);

      // Shuffled order & lowercase
      expect(cluster.matchesSelection(['fenâ', 'vahdet', 'hayret', 'tecelli']), isTrue);

      // Incomplete selection
      expect(cluster.matchesSelection(['VAHDET', 'TECELLİ', 'FENÂ']), isFalse);

      // 4 words with 1 wrong word
      expect(cluster.matchesSelection(['VAHDET', 'TECELLİ', 'FENÂ', 'AŞK']), isFalse);
    });

    test('HavzaModel provides 4 clusters and 16 shuffled words', () {
      final havza = SampleHavzalar.allHavzalar[0];
      expect(havza.clusters.length, equals(4));

      final allWords = havza.allWordsShuffled;
      expect(allWords.length, equals(16));
    });

    test('HikmetKumeleriNotifier toggles selection with max 4 constraint', () {
      final notifier = HikmetKumeleriNotifier();

      expect(notifier.state.selectedWords, isEmpty);

      notifier.toggleWordSelection('VAHDET');
      notifier.toggleWordSelection('TECELLİ');
      notifier.toggleWordSelection('FENÂ');
      notifier.toggleWordSelection('HAYRET');
      expect(notifier.state.selectedWords.length, equals(4));

      // Attempt 5th word (should not be added)
      notifier.toggleWordSelection('AŞK');
      expect(notifier.state.selectedWords.length, equals(4));

      // Toggle off
      notifier.toggleWordSelection('VAHDET');
      expect(notifier.state.selectedWords.length, equals(3));
      expect(notifier.state.selectedWords.contains('VAHDET'), isFalse);
    });

    test('HikmetKumeleriNotifier verifies correct cluster and completes Havza with Gold Merit', () async {
      final notifier = HikmetKumeleriNotifier();
      final havza = notifier.state.currentHavza;

      // Solve all 4 clusters in sequence
      for (final cluster in havza.clusters) {
        for (final word in cluster.words) {
          notifier.toggleWordSelection(word);
        }
        await notifier.submitSelection();
      }

      expect(notifier.state.solvedClusters.length, equals(4));
      expect(notifier.state.remainingWords, isEmpty);
      expect(notifier.state.isCompleted, isTrue);
      expect(notifier.state.icazetname, isNotNull);
      expect(notifier.state.icazetname!.isGoldMerit, isTrue);
      expect(notifier.state.icazetname!.rankTitle, contains('Hakîm'));
    });

    test('HikmetKumeleriNotifier provides Şerh Fısıltısı hint', () {
      final notifier = HikmetKumeleriNotifier();

      expect(notifier.state.hintMessage, isNull);
      notifier.requestHint();
      expect(notifier.state.hintMessage, isNotNull);
      expect(notifier.state.hintMessage, contains('Şerh Fısıltısı'));
    });

    test('3 words matching triggers one-away whisper and preserves selected words', () async {
      final notifier = HikmetKumeleriNotifier();
      // Select 3 words from cluster 0 (VAHDET, TECELLİ, FENÂ) + 1 wrong word from cluster 1 (TEVEKKÜL)
      notifier.toggleWordSelection('VAHDET');
      notifier.toggleWordSelection('TECELLİ');
      notifier.toggleWordSelection('FENÂ');
      notifier.toggleWordSelection('TEVEKKÜL');

      await notifier.submitSelection();

      expect(notifier.state.hintMessage, contains('Zarif bir yakınlık'));
      expect(notifier.state.selectedWords.length, equals(4));
      expect(notifier.state.mistakesCount, equals(1));
    });
  });
}
