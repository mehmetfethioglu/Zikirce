import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/services/quran_page_repository.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/ezber/data/hifz_store_repository.dart';
import 'package:zikirce/features/ezber/domain/hifz_curriculum_planner.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_models.dart';
import 'package:zikirce/features/ezber/domain/hifz_workshop_engine.dart';
import 'package:zikirce/features/ezber/domain/interactive_talim_models.dart';
import 'package:zikirce/features/ezber/domain/smart_distractors_service.dart';
import 'package:zikirce/features/ezber/domain/verse_chunker_service.dart';
import 'package:zikirce/features/ezber/presentation/widgets/hifz_curriculum_wizard_sheet.dart';
import 'package:zikirce/features/ezber/presentation/widgets/hifz_workshop_mask_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('HifzCurriculumPlanner Unit Tests', () {
    test('calculates Amme and Ottoman cyclic projections accurately', () {
      final now = DateTime(2026, 12, 5);
      final amma = HifzCurriculumPlanner.calculateProjection(
        config: const HifzCurriculumConfig(
          method: HifzCurriculumMethod.ammaJuz,
          dailyPacePages: 0.5,
          studyDaysPerWeek: 6,
        ),
        statusesByPage: const {},
        now: now,
      );
      expect(amma.totalTargetPages, 23);
      expect(amma.remainingPages, 23);
      expect(amma.estimatedStudyDays, 46);
      expect(amma.estimatedCalendarDays, 54);
      expect(HifzCurriculumPlanner.formatTurkishDate(amma.projectedCompletionDate), '28 Ocak 2027');

      final ottoman = HifzCurriculumPlanner.calculateProjection(
        config: const HifzCurriculumConfig(
          method: HifzCurriculumMethod.ottomanCyclic,
          dailyPacePages: 1.0,
          studyDaysPerWeek: 7,
        ),
        statusesByPage: const {},
        now: now,
      );
      expect(ottoman.totalTargetPages, 604);
      expect(ottoman.estimatedCalendarDays, 604);
    });
  });

  group('HifzWorkshopEngine Unit Tests', () {
    test('buildCumulativeChainSteps builds rabt steps and optional page-end ulama', () {
      final steps = HifzWorkshopEngine.buildCumulativeChainSteps(
        verseCount: 4,
        includePageEndUlama: true,
      );
      expect(steps.map((s) => s.verseIndices).toList(), [
        [0],
        [1],
        [0, 1],
        [2],
        [0, 1, 2],
        [3],
        [0, 1, 2, 3],
        [3, 4],
      ]);
      expect(steps.last.isPageEndUlama, isTrue);
      expect(steps.first.isLinkingStep, isFalse);
      expect(steps[2].isLinkingStep, isTrue);
    });

    test('shouldMaskWord handles light35, ayahStartsOnly, and fullCover', () {
      // light35: masks 3rd, 6th, ... words (indices 2, 5)
      expect(
        HifzWorkshopEngine.shouldMaskWord(wordIndex: 0, totalWords: 6, level: HifzMaskLevel.light35),
        isFalse,
      );
      expect(
        HifzWorkshopEngine.shouldMaskWord(wordIndex: 2, totalWords: 6, level: HifzMaskLevel.light35),
        isTrue,
      );

      // ayahStartsOnly: keeps first 2 words visible when >= 4 words
      expect(
        HifzWorkshopEngine.shouldMaskWord(wordIndex: 1, totalWords: 5, level: HifzMaskLevel.ayahStartsOnly),
        isFalse,
      );
      expect(
        HifzWorkshopEngine.shouldMaskWord(wordIndex: 2, totalWords: 5, level: HifzMaskLevel.ayahStartsOnly),
        isTrue,
      );

      // fullCover: masks all words
      expect(
        HifzWorkshopEngine.shouldMaskWord(wordIndex: 0, totalWords: 5, level: HifzMaskLevel.fullCover),
        isTrue,
      );
    });

    test('echoPauseDuration clamps between 2500ms and 18000ms', () {
      expect(
        HifzWorkshopEngine.echoPauseDuration(const Duration(milliseconds: 500)),
        const Duration(milliseconds: 2500),
      );
      expect(
        HifzWorkshopEngine.echoPauseDuration(const Duration(seconds: 4)),
        const Duration(seconds: 5),
      );
      expect(
        HifzWorkshopEngine.echoPauseDuration(const Duration(seconds: 25)),
        const Duration(milliseconds: 18000),
      );
    });
  });

  group('Mutesabih & Multi-Blank Unit Tests', () {
    test('computeMutesabihScore ranks lexically similar verses higher', () {
      final target = QuranAyatModel(
        id: 1,
        sureId: 2,
        ayetId: 25,
        ayetNumber: '25',
        ayetText: 'وَبَشِّرِ الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ',
      );
      final similar = QuranAyatModel(
        id: 2,
        sureId: 10,
        ayetId: 9,
        ayetNumber: '9',
        ayetText: 'إِنَّ الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ',
      );
      final unrelated = QuranAyatModel(
        id: 3,
        sureId: 112,
        ayetId: 1,
        ayetNumber: '1',
        ayetText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
      );

      expect(
        SmartDistractorsService.computeMutesabihScore(target, similar),
        greaterThan(SmartDistractorsService.computeMutesabihScore(target, unrelated)),
      );
    });

    test('buildBlankQuestion supports easy, medium, and hard blank counts', () {
      final chunk = VerseChunk(
        chunkIndex: 1,
        totalChunks: 1,
        text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ مَالِكِ يَوْمِ الدِّينِ',
        words: const ['بِسْمِ', 'اللَّهِ', 'الرَّحْمَٰنِ', 'الرَّحِيمِ', 'مَالِكِ', 'يَوْمِ', 'الدِّينِ'],
      );
      final pool = [
        QuranAyatModel(id: 1, sureId: 1, ayetId: 1, ayetNumber: '1', ayetText: chunk.text),
        QuranAyatModel(id: 2, sureId: 1, ayetId: 2, ayetNumber: '2', ayetText: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'),
        QuranAyatModel(id: 3, sureId: 1, ayetId: 5, ayetNumber: '5', ayetText: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ'),
      ];

      final easy = TalimQuestionGenerator.buildBlankQuestion(
        chunk: chunk,
        allVerses: pool,
        difficulty: BoslukDifficulty.easy,
      );
      final medium = TalimQuestionGenerator.buildBlankQuestion(
        chunk: chunk,
        allVerses: pool,
        difficulty: BoslukDifficulty.medium,
      );
      final hard = TalimQuestionGenerator.buildBlankQuestion(
        chunk: chunk,
        allVerses: pool,
        difficulty: BoslukDifficulty.hard,
      );

      expect(easy!.blankIndices.length, 1);
      expect(medium!.blankIndices.length, 2);
      expect(hard!.blankIndices.length, 3);
      expect(hard.options.length, greaterThanOrEqualTo(5));
    });
  });

  group('Hifz Phase 2 Widget Tests', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('HifzCurriculumWizardSheet updates projection and persists config', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: HifzCurriculumWizardSheet(
                  statusesOverride: {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hafızlık Program Sihirbazı'), findsOneWidget);
      expect(find.textContaining('23 kalan sayfa'), findsOneWidget);

      await tester.tap(find.text('Osmanlı Dönüşlü Usul'));
      await tester.pumpAndSettle();
      expect(find.textContaining('604 kalan sayfa'), findsOneWidget);

      await tester.tap(find.byKey(const Key('hifz_wizard_save_btn')));
      await tester.pumpAndSettle();

      final saved = await const HifzStoreRepository().loadCurriculumConfig(UserSession.defaultSessionId);
      expect(saved.isConfigured, isTrue);
      expect(saved.method, HifzCurriculumMethod.ottomanCyclic);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('HifzWorkshopMaskView reveals hidden word and records ayah mistake', (tester) async {
      final verse = QuranAyatModel(
        id: 1,
        sureId: 112,
        ayetId: 1,
        ayetNumber: '1',
        ayetText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
      );
      final revealed = <String>{};
      final mistakes = <int>{};

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setLocalState) => HifzWorkshopMaskView(
                  verses: [verse],
                  maskLevel: HifzMaskLevel.fullCover,
                  revealedWordKeys: revealed,
                  mistakeAyahs: mistakes,
                  arabicFont: 'mushaf',
                  cardBg: Colors.white,
                  borderStroke: Colors.grey.shade300,
                  primaryText: Colors.black87,
                  secondaryText: Colors.black54,
                  accent: const Color(0xFF2D7D76),
                  onMaskLevelChanged: (_) {},
                  onRevealWord: (ayahId, key) => setLocalState(() {
                    revealed.add(key);
                    mistakes.add(ayahId);
                  }),
                  onResetMasks: () {},
                  onPlayHintAudio: (_) {},
                  onFinishAndRate: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hifz_masked_word_112_1_0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('hifz_masked_word_112_1_0')));
      await tester.pumpAndSettle();

      expect(mistakes, contains(1));
      expect(find.textContaining('1 ayette takılma işaretlendi'), findsOneWidget);
    });
  });
}
