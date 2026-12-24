import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/services/quran_page_repository.dart';
import 'package:zikirce/features/kuran/data/tilavet_secdesi_data.dart';
import 'package:zikirce/features/kuran/presentation/widgets/mushaf_ayah_span_composer.dart';
import 'package:zikirce/features/kuran/presentation/widgets/mushaf_classic_surah_group.dart';
import 'package:zikirce/features/kuran/presentation/widgets/quran_tracked_paragraph.dart';
import 'package:zikirce/features/kuran/presentation/widgets/tilavet_secdesi_guide_sheet.dart';
import 'package:zikirce/features/kuran/presentation/widgets/tilavet_secdesi_verse_info_sheet.dart';
import 'package:zikirce/features/kuran/presentation/widgets/zikirce_ayah_stop_marker.dart';
import 'package:zikirce/features/kuran/providers/kuran_providers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ZikirceAyahStopMarker notification bubble', () {
    testWidgets(
      'renders ZikirceSecdeNotificationBubble only when isSecde is true',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  ZikirceAyahStopMarker(
                    number: '١٤',
                    isDark: false,
                    isHighlight: false,
                    isSecde: false,
                    fontFamily: 'AmasyaAbay',
                  ),
                  ZikirceAyahStopMarker(
                    number: '١٥',
                    isDark: false,
                    isHighlight: false,
                    isSecde: true,
                    fontFamily: 'AmasyaAbay',
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.byType(ZikirceSecdeNotificationBubble), findsOneWidget);
        expect(find.text('۩'), findsOneWidget);
      },
    );
  });

  group('MushafClassicSurahGroup Sajdah flow', () {
    late QuranAyatModel normalAyat;
    late QuranAyatModel secdeAyat;
    late MealAyatModel secdeMeal;
    late QuranPageData pageData;

    setUp(() {
      normalAyat = QuranAyatModel(
        id: 1,
        sureId: 13,
        ayetId: 14,
        ayetNumber: '١٤',
        ayetText: 'لَهُ دَعْوَةُ الْحَقِّ',
        page: 251,
      );
      secdeAyat = QuranAyatModel(
        id: 2,
        sureId: 13,
        ayetId: 15,
        ayetNumber: '١٥',
        ayetText:
            'وَلِلّٰهِ يَسْجُدُ مَنْ فِي السَّمٰوَاتِ وَالْاَرْضِ طَوْعًا وَكَرْهًا',
        page: 251,
      );
      secdeMeal = MealAyatModel(
        id: 2,
        sureId: 13,
        ayetId: 15,
        ayetNumber: '15',
        ayetText:
            'Göklerde ve yerde bulunanlar da onların gölgeleri de sabah akşam ister istemez yalnızca Allah\'a secde ederler.',
        page: 251,
      );
      pageData = QuranPageData(
        pageNo: 251,
        cuzNo: 13,
        arCuzNo: '١٣',
        arPageNo: '٢٥١',
        mealSureLabel: "Ra'd",
        quranSureLabel: 'سورة الرعد',
        quranAyats: [normalAyat, secdeAyat],
        mealAyats: [secdeMeal],
      );
    });

    testWidgets(
      'removes inline Secde text, shows bubble on verse marker, and opens info sheet on tap',
      (tester) async {
        final recognizerPool = MushafRecognizerPool();
        addTearDown(recognizerPool.disposeAll);
        final paragraphKeys = <String, GlobalKey<QuranTrackedParagraphState>>{};
        QuranAyatModel? tappedNormalAyat;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: MushafClassicSurahGroup(
                    pageData: pageData,
                    groupIndex: 0,
                    group: pageData.quranAyats,
                    isShortPage: false,
                    isDark: false,
                    isTvMode: false,
                    isArrowTrackingMode: false,
                    fontFamily: 'AmasyaAbay',
                    baseFontSize: 28,
                    lineHeight: 1.9,
                    isBoldArabic: false,
                    highlightDivineWords: true,
                    primaryTextColor: const Color(0xFF261E17),
                    waqfColor: const Color(0xFFD32F2F),
                    audioState: KuranAudioState(),
                    recognizerPool: recognizerPool,
                    paragraphKeys: paragraphKeys,
                    onRegisterActiveParagraph: (_) {},
                    onTapAyah: (ayat, _) => tappedNormalAyat = ayat,
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(ZikirceSecdeInlineBadge), findsNothing);
        expect(find.text('سَجْدَة • Secde'), findsNothing);
        expect(find.byType(ZikirceSecdeNotificationBubble), findsOneWidget);

        // Normal ayet numarasina dokununca mevcut onTapAyah tetiklenir, info sheet acilmaz
        await tester.tap(find.byKey(const ValueKey<String>('mushaf_stop_13_14')));
        await tester.pumpAndSettle();
        expect(tappedNormalAyat?.ayetId, equals(14));
        expect(find.byType(TilavetSecdeVerseInfoSheet), findsNothing);

        // Secde ayetinin numarasina/bildirim balonuna dokununca bilgi sayfasi acilir
        await tester.tap(find.byKey(const ValueKey<String>('mushaf_stop_13_15')));
        await tester.pumpAndSettle();

        expect(find.byType(TilavetSecdeVerseInfoSheet), findsOneWidget);
        expect(find.text('2. Tilâvet Secdesi Âyeti'), findsOneWidget);
        expect(find.textContaining('Göklerde ve yerde bulunanlar'), findsOneWidget);

        final scrollable = find.descendant(
          of: find.byType(TilavetSecdeVerseInfoSheet),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text('Tilâvet Secdesinin Hikmeti'),
          180,
          scrollable: scrollable,
        );
        expect(find.text('Tilâvet Secdesinin Hikmeti'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Tilâvet Secdesinin Hükmü'),
          220,
          scrollable: scrollable,
        );
        expect(find.text('Tilâvet Secdesinin Hükmü'), findsOneWidget);
        expect(find.text('Vâcip'), findsOneWidget);
        expect(find.text('Sünnet-i Müekkede'), findsOneWidget);
      },
    );

    testWidgets(
      'opens TilavetSecdesiGuideSheet from info sheet footer button',
      (tester) async {
        final secdeItem = TilavetSecdesiData.getSecdeForVerse(13, 15)!;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      onPressed: () => TilavetSecdeVerseInfoSheet.show(
                        context,
                        secdeItem: secdeItem,
                      ),
                      child: const Text('Aç'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Aç'));
        await tester.pumpAndSettle();
        expect(find.byType(TilavetSecdeVerseInfoSheet), findsOneWidget);

        await tester.tap(find.text('Nasıl Yapılır? & Secde Rehberi'));
        await tester.pumpAndSettle();

        expect(find.byType(TilavetSecdeVerseInfoSheet), findsNothing);
        expect(find.byType(TilavetSecdesiGuideSheet), findsOneWidget);
      },
    );
  });
}
