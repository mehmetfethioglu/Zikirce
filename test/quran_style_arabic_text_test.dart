import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/utils/quran_word_highlighter.dart';
import 'package:zikirce/core/widgets/quran_style_arabic_text.dart';
import 'package:zikirce/features/kuran/providers/kuran_typography_providers.dart';
import 'package:zikirce/features/settings/providers/settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('QuranStyleArabicText & MixedQuranArabicText', () {
    testWidgets(
      'applies selected Quran font, bold state, divine highlighting and RTL StrutStyle',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              arabicFontFamilyProvider.overrideWith(
                (ref) => QuranFontNotifier()..state = 'mushaf',
              ),
              isBoldArabicProvider.overrideWithValue(true),
              highlightDivineWordsProvider.overrideWith(
                (ref) => HighlightDivineWordsNotifier()..state = true,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: QuranStyleArabicText(
                  text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                  fontSize: 22,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final richWidget = tester.widget<Text>(find.byType(Text));
        expect(richWidget.textDirection, TextDirection.rtl);
        expect(richWidget.strutStyle?.fontFamily, 'mushaf');
        expect(richWidget.strutStyle?.forceStrutHeight, isTrue);

        final rootSpan = richWidget.textSpan! as TextSpan;
        final childSpans = (rootSpan.children ?? const <InlineSpan>[])
            .whereType<TextSpan>()
            .toList();
        expect(childSpans, isNotEmpty);
        expect(
          childSpans.every((s) => s.style?.fontFamily == 'mushaf'),
          isTrue,
        );
        expect(
          childSpans.every((s) => s.style?.fontWeight == FontWeight.bold),
          isTrue,
        );
        final divineColor = QuranWordHighlighter.getDivineWordColor(false);
        expect(
          childSpans.any((s) => s.style?.color == divineColor),
          isTrue,
        );
      },
    );

    testWidgets(
      'MixedQuranArabicText interleaves Latin prose and Kur\'an styled Arabic runs',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              arabicFontFamilyProvider.overrideWith(
                (ref) => QuranFontNotifier()..state = 'AmasyaAbay',
              ),
              isBoldArabicProvider.overrideWithValue(false),
              highlightDivineWordsProvider.overrideWith(
                (ref) => HighlightDivineWordsNotifier()..state = true,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: MixedQuranArabicText(
                  text: 'Örneğin جَٓاءَ ve اللَّهُ ifadeleri geçer.',
                  style: TextStyle(fontSize: 16, color: Colors.black87),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final richWidget = tester.widget<Text>(find.byType(Text));
        final rootSpan = richWidget.textSpan! as TextSpan;
        final spans = (rootSpan.children ?? const <InlineSpan>[])
            .whereType<TextSpan>()
            .toList();
        expect(spans.any((s) => s.text?.contains('Örneğin') ?? false), isTrue);
        expect(
          spans.any((s) => s.style?.fontFamily == 'AmasyaAbay'),
          isTrue,
        );
      },
    );

    testWidgets(
      'MixedQuranArabicText uses plain Text when string has no Arabic',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: MixedQuranArabicText(
                  text: 'Sadece Türkçe soru metni.',
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final widget = tester.widget<Text>(find.byType(Text));
        expect(widget.data, 'Sadece Türkçe soru metni.');
        expect(widget.textSpan, isNull);
      },
    );
  });
}
