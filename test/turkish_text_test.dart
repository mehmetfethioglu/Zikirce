import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/utils/turkish_text.dart';

void main() {
  group('TurkishText', () {
    test('normalizes Turkish dotted/dotless i and circumflex vowels', () {
      expect(TurkishText.normalize('afiyet'), 'AFİYET');
      expect(TurkishText.normalize('Âbide'), 'ABİDE');
      expect(TurkishText.normalize('ilîm'), 'İLİM');
      expect(TurkishText.normalize('ışık'), 'IŞIK');
      expect(TurkishText.normalize('sükûn'), 'SÜKUN');
      expect(TurkishText.normalize('  çöğüş  '), 'ÇÖĞÜŞ');
    });

    test('converts uppercase Turkish text to proper lowercase', () {
      expect(TurkishText.toLower('AFİYET'), 'afiyet');
      expect(TurkishText.toLower('IŞIK'), 'ışık');
      expect(TurkishText.toLower('ÇÖĞÜŞ'), 'çöğüş');
    });

    test('checks multiset constructibility accurately', () {
      final letters = ['A', 'F', 'İ', 'Y', 'E', 'T'];
      expect(TurkishText.canBuildFrom('afiyet', letters), isTrue);
      expect(TurkishText.canBuildFrom('ayet', letters), isTrue);
      expect(TurkishText.canBuildFrom('aafet', letters), isFalse);
      expect(TurkishText.canBuildFrom('kalem', letters), isFalse);
    });

    test('formats dateKey deterministically', () {
      expect(TurkishText.dateKey(DateTime(2026, 3, 5)), '2026-03-05');
      expect(TurkishText.dateKey(DateTime(2026, 11, 26)), '2026-11-26');
    });
  });
}
