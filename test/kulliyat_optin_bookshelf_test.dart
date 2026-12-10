import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/features/kuran/data/islamic_bookshelf_models.dart';
import 'package:zikirce/features/kuran/presentation/widgets/tahrir_bookshelf_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Külliyat Opt-In Bookshelf Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('fresh IslamicBookshelfNotifier starts empty (no books visible)', () async {
      final notifier = IslamicBookshelfNotifier();
      await notifier.reloadFromPrefs();

      expect(notifier.state.isNotEmpty, isTrue);
      expect(notifier.state.where((b) => b.isVisible), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('zikirce_tahrir_bookshelf_optin_migrated_v3'), isTrue);
    });

    test('fresh install with LastReadPage > 1 auto-adds only Mushaf to shelf', () async {
      SharedPreferences.setMockInitialValues({'LastReadPage': 12});
      final notifier = IslamicBookshelfNotifier();
      await notifier.reloadFromPrefs();

      final visible = notifier.state.where((b) => b.isVisible).toList();
      expect(visible.length, 1);
      expect(visible.first.id, 'book_mushaf');
      expect(visible.first.currentPage, 12);
      expect(visible.first.hasStartedReading, isTrue);
    });

    test('legacy v2 migration keeps only started books when all were default visible', () async {
      final legacyBooks = IslamicBookshelfCatalog.defaultBooks()
          .map(
            (b) => b.copyWith(
              isVisible: true,
              hasStartedReading: b.id == 'book_meal_diyanet',
              currentPage: b.id == 'book_meal_diyanet' ? 24 : 1,
            ).toJson(),
          )
          .toList();
      SharedPreferences.setMockInitialValues({
        'zikirce_tahrir_bookshelf_v2': jsonEncode(legacyBooks),
      });

      final notifier = IslamicBookshelfNotifier();
      await notifier.reloadFromPrefs();

      final visible = notifier.state.where((b) => b.isVisible).toList();
      expect(visible.length, 1);
      expect(visible.first.id, 'book_meal_diyanet');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('zikirce_tahrir_bookshelf_optin_migrated_v3'), isTrue);
    });

    test('legacy v2 migration preserves explicit user customization (some false)', () async {
      final customBooks = IslamicBookshelfCatalog.defaultBooks()
          .map(
            (b) => b.copyWith(
              isVisible: b.id == 'book_meal_elmalili_sade' || b.id == 'book_mushaf',
              hasStartedReading: b.id == 'book_mushaf',
            ).toJson(),
          )
          .toList();
      SharedPreferences.setMockInitialValues({
        'zikirce_tahrir_bookshelf_v2': jsonEncode(customBooks),
      });

      final notifier = IslamicBookshelfNotifier();
      await notifier.reloadFromPrefs();

      final visibleIds =
          notifier.state.where((b) => b.isVisible).map((b) => b.id).toSet();
      expect(visibleIds, {'book_mushaf', 'book_meal_elmalili_sade'});
    });

    test('updateBookProgress, setBookVisibility, moveVisibleBookOrder, and reset behave cleanly',
        () async {
      final notifier = IslamicBookshelfNotifier();
      await notifier.reloadFromPrefs();

      await notifier.updateBookProgress('book_tafseer_kuran_yolu', 5);
      await notifier.setBookVisibility('book_meal_diyanet', true);

      var visible = notifier.state.where((b) => b.isVisible).toList();
      expect(visible.map((b) => b.id).toList(), [
        'book_meal_diyanet',
        'book_tafseer_kuran_yolu',
      ]);

      await notifier.moveVisibleBookOrder('book_tafseer_kuran_yolu', -1);
      visible = notifier.state.where((b) => b.isVisible).toList();
      expect(visible.map((b) => b.id).toList(), [
        'book_tafseer_kuran_yolu',
        'book_meal_diyanet',
      ]);

      await notifier.resetLayoutKeepProgress();
      visible = notifier.state.where((b) => b.isVisible).toList();
      expect(visible.map((b) => b.id).toList(), ['book_tafseer_kuran_yolu']);
      expect(visible.first.currentPage, 5);
    });

    testWidgets('TahrirBookshelfSection shows empty card initially and lets user add a book',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: TahrirBookshelfSection(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kitaplığınız henüz boş'), findsOneWidget);
      final addBtn = find.byKey(const Key('kulliyat_empty_add_book_btn'));
      expect(addBtn, findsOneWidget);

      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      final addDiyanet = find.byKey(const Key('kulliyat_add_book_book_meal_diyanet'));
      await tester.ensureVisible(addDiyanet);
      await tester.tap(addDiyanet);
      await tester.pumpAndSettle();

      Navigator.of(tester.element(find.text('Kitaplık & Ekle'))).pop();
      await tester.pumpAndSettle();

      expect(find.text('Kitaplığınız henüz boş'), findsNothing);
      expect(find.text('Diyanet Vakfı Meâli'), findsOneWidget);
    });
  });
}
