import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/core/utils/turkish_text.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/features/puzzle/presentation/widgets/letter_matrix_board.dart';
import 'package:lugat/features/puzzle/presentation/widgets/letter_matrix_tile.dart';
import 'package:lugat/features/session/presentation/screens/session_screen.dart';
import 'package:lugat/features/session/presentation/widgets/quote_guess_stage_view.dart';
import 'package:lugat/features/session/presentation/widgets/session_arena_backdrop.dart';
import 'package:lugat/features/session/presentation/widgets/session_power_orb.dart';
import 'package:lugat/features/session/presentation/widgets/session_word_tray.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RedesignFakeLevelRepo implements LevelRepository {
  final _packs = const [
    QuotePack(
      id: 'rn_sozler',
      title: 'Sözler',
      subtitle: 'İman ve Kur\'an hakikatleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'auto_stories',
      accentHex: '#2A6B5C',
    ),
  ];

  final _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Birinci Söz',
      template: 'Güzel {0} ve {1}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'KALEM',
          display: 'Kalem',
          surface: 'kalem',
          clue: 'Yazı yazmaya yarayan araç',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'KELAM',
          display: 'Kelâm',
          surface: 'kelâm',
          clue: 'Anlamlı söz, ifade',
          row: 0,
          col: 0,
        ),
      ],
    ),
    PuzzleLevel(
      id: 2,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'İkinci Söz',
      template: '{0} ve {1} büyük nimettir.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'AFİYET',
          display: 'Afiyet',
          surface: 'Afiyet',
          clue: 'Sağlık, esenlik',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'HİKMET',
          display: 'Hikmet',
          surface: 'hikmet',
          clue: 'Bilgelik ve gizli gaye',
          row: 0,
          col: 0,
        ),
      ],
    ),
    PuzzleLevel(
      id: 3,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Üçüncü Söz',
      template: '{0} ve {1} ile huzur bulunur.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'RAHMET',
          display: 'Rahmet',
          surface: 'Rahmet',
          clue: 'Esirgeme ve merhamet',
          row: 0,
          col: 0,
        ),
        PlacedWord(
          index: 1,
          word: 'KUDRET',
          display: 'Kudret',
          surface: 'kudret',
          clue: 'Sonsuz güç',
          row: 0,
          col: 0,
        ),
      ],
    ),
  ];

  @override
  List<QuotePack> get packs => _packs;

  @override
  List<PuzzleLevel> levelsInPack(String packId) =>
      _levels.where((l) => l.packId == packId).toList(growable: false);

  @override
  QuotePack? packById(String id) =>
      _packs.where((p) => p.id == id).firstOrNull;

  @override
  int get corpusVersion => 4;

  @override
  Future<void> reloadFromCache() async {}

  @override
  Future<void> ensureLoaded() async {}

  @override
  PuzzleLevel getDailyLevel(DateTime date) => _levels.first;

  @override
  PuzzleLevel getLevel(int id) => _levels[(id - 1) % _levels.length];

  @override
  List<PuzzleLevel> get levels => _levels;
}

class _RedesignFakeDictRepo implements DictionaryRepository {
  final _entries = const [
    DictionaryEntry(
      key: 'KALEM',
      display: 'Kalem',
      clue: 'Yazı yazmaya yarayan araç',
      meaning: 'Yazı yazmaya yarayan araç',
      tier: 1,
      normalizedClue: 'YAZI YAZMAYA YARAYAN ARAÇ',
    ),
    DictionaryEntry(
      key: 'HİKMET',
      display: 'Hikmet',
      clue: 'Bilgelik ve gizli gaye',
      meaning: 'Bilgelik, faydalı ilim',
      tier: 1,
      normalizedClue: 'BİLGELİK VE GİZLİ GAYE',
    ),
  ];

  @override
  Future<void> ensureLoaded() async {}

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) =>
      const [];

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => _entries;

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      _entries;

  @override
  DictionaryEntry? lookup(String normalizedKey) {
    final norm = TurkishText.normalize(normalizedKey);
    return _entries.where((e) => e.key == norm).firstOrNull;
  }

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => _entries;

  @override
  int get totalCount => _entries.length;
}

Future<void> _pumpSessionAtSize(
  WidgetTester tester, {
  required Size size,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_RedesignFakeLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_RedesignFakeDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const SessionScreen(packId: 'rn_sozler', quoteCount: 3),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  testWidgets(
    'Session arena renders 3D backdrop, board, word tray & power orbs cleanly on 390x844 and transitions to QuoteGuessStageView',
    (tester) async {
      await _pumpSessionAtSize(tester, size: const Size(390, 844));

      expect(find.byType(SessionArenaBackdrop), findsOneWidget);
      expect(find.byType(LetterMatrixBoard), findsOneWidget);
      expect(find.byType(SessionWordTray), findsOneWidget);
      expect(find.byType(SessionPowerOrb), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      // Tap the second masked word chip inside SessionWordTray's Wrap to change spotlight clue
      final chips = find.descendant(
        of: find.descendant(
          of: find.byType(SessionWordTray),
          matching: find.byType(Wrap),
        ),
        matching: find.byType(GestureDetector),
      );
      expect(chips, findsWidgets);
      await tester.tap(chips.at(1));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);

      // Transition to Phase 2 (QuoteGuessStageView)
      await tester.tap(find.text('3 Vecizeyi Aç'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(QuoteGuessStageView), findsOneWidget);
      expect(find.text('Vecize Tahmin Oyunu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Session arena fits narrow 360x640 screen without RenderFlex overflow',
    (tester) async {
      await _pumpSessionAtSize(tester, size: const Size(360, 640));

      expect(find.byType(SessionArenaBackdrop), findsOneWidget);
      expect(find.byType(LetterMatrixBoard), findsOneWidget);
      expect(find.byType(SessionWordTray), findsOneWidget);
      expect(find.byType(SessionPowerOrb), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(SessionWordTray),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final gridSize in [9, 12]) {
    testWidgets(
      'LetterMatrixBoard ${gridSize}x$gridSize tiles stay strictly inside board frame on 340px width',
      (tester) async {
        final rowStr = 'A' * gridSize;
        final level = PuzzleLevel(
          id: 99,
          packId: 'rn_sozler',
          tier: 1,
          author: 'Test',
          source: 'Test',
          template: 'Test',
          letters: const [],
          rows: gridSize,
          cols: gridSize,
          gridRows: List<String>.filled(gridSize, rowStr),
          words: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 340,
                  height: 400,
                  child: LetterMatrixBoard(
                    level: level,
                    foundWords: const {},
                    hintedCells: const {},
                    activePath: const [],
                    hapticsEnabled: false,
                    onPathChanged: (_) {},
                    onPathCommitted: () {},
                  ),
                ),
              ),
            ),
          ),
        );

        final boardRect = tester.getRect(find.byType(LetterMatrixBoard));
        final tiles = tester.widgetList<MatrixLetterTile>(
          find.byType(MatrixLetterTile),
        );
        expect(tiles.length, gridSize * gridSize);

        for (final tile in find.byType(MatrixLetterTile).evaluate()) {
          final tileRect = tester.getRect(find.byWidget(tile.widget));
          expect(tileRect.left, greaterThanOrEqualTo(boardRect.left + 6));
          expect(tileRect.right, lessThanOrEqualTo(boardRect.right - 6));
          expect(tileRect.top, greaterThanOrEqualTo(boardRect.top + 6));
          expect(tileRect.bottom, lessThanOrEqualTo(boardRect.bottom - 6));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
