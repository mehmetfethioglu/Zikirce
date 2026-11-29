import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahrir/core/l10n/tahrir_localizations.dart';
import 'package:tahrir/features/reader/domain/reading_mode_hysteresis.dart';
import 'package:tahrir/features/reader/engine/text_segmenter.dart';
import 'package:tahrir/features/reader/presentation/widgets/reader_empty_cover_page.dart';
import 'package:tahrir/features/reader/presentation/widgets/reader_footnotes_section.dart';
import 'package:tahrir/features/reader/presentation/widgets/reader_page_slider.dart';
import 'package:tahrir/features/reader/presentation/widgets/reader_pro_shield_card.dart';
import 'package:tahrir/features/reader/presentation/widgets/reader_view_selector_bar.dart';

Widget _wrapLocalized(Widget child, {Locale locale = const Locale('tr')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: TahrirLocalizations.supportedLocales,
    localizationsDelegates: const [
      TahrirLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  );
}

void main() {
  group('Modular Reader Widgets & Accessibility Tests', () {
    testWidgets(
        'ReaderPageSlider renders localized page count and triggers navigation callbacks',
        (tester) async {
      int jumpedTo = -1;
      bool prevTapped = false;
      bool nextTapped = false;

      await tester.pumpWidget(
        _wrapLocalized(
          ReaderPageSlider(
            currentPage: 2,
            totalPages: 10,
            onPreviousPage: () => prevTapped = true,
            onNextPage: () => nextTapped = true,
            onJumpToPage: (p) => jumpedTo = p,
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page 2/10'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      expect(prevTapped, isTrue);
      expect(nextTapped, isTrue);
      expect(jumpedTo, equals(-1));
    });

    testWidgets(
        'ReaderViewSelectorBar exposes Semantics and handles locked vs unlocked modes',
        (tester) async {
      ReaderDisplayMode? selected;
      bool lockedTapped = false;

      await tester.pumpWidget(
        _wrapLocalized(
          ReaderViewSelectorBar(
            displayMode: ReaderDisplayMode.originalPdf,
            isPro: false,
            onSelectMode: (m) => selected = m,
            onLockedTap: () => lockedTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akış'), findsOneWidget);
      expect(find.text('Baskı'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);

      await tester.tap(find.text('Akış'));
      expect(lockedTapped, isTrue);
      expect(selected, isNull);

      await tester.tap(find.text('PDF'));
      expect(selected, equals(ReaderDisplayMode.originalPdf));
    });

    testWidgets(
        'ReaderProShieldCard, ReaderFootnotesSection, and ReaderEmptyCoverPage render cleanly',
        (tester) async {
      bool unlockTapped = false;
      bool pdfFallbackTapped = false;

      await tester.pumpWidget(
        _wrapLocalized(
          SingleChildScrollView(
            child: Column(
              children: [
                ReaderProShieldCard(
                  showOriginalPdfFallback: true,
                  onUnlockPro: () => unlockTapped = true,
                  onContinueOriginalPdf: () => pdfFallbackTapped = true,
                ),
                const ReaderFootnotesSection(
                  footnotes: [
                    PageFootnote(
                      key: '1',
                      content: 'Buhârî, İman, 1.',
                    ),
                  ],
                ),
                ReaderEmptyCoverPage(
                  currentPage: 1,
                  totalPages: 5,
                  onOpenOriginalPdf: () {},
                  onNextPage: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SAYFA DİPNOTLARI'), findsOneWidget);
      expect(find.text('Buhârî, İman, 1.'), findsOneWidget);
      expect(find.text('Kitap Kapağı / Ön Sayfa'), findsOneWidget);

      await tester.tap(find.text('✨ Pro Aç • veya 3 Reklamla 24s Pro'));
      await tester.tap(
          find.text('📄 Orijinal PDF Görünümünde Ücretsiz Okumaya Devam Et'));
      expect(unlockTapped, isTrue);
      expect(pdfFallbackTapped, isTrue);
    });
  });
}
