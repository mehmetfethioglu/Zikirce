import 'dart:async';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/app/router/app_deep_link_router.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/services/quran_page_repository.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/ezber/data/hifz_arabic_stt_service.dart';
import 'package:zikirce/features/ezber/data/hifz_refik_repository.dart';
import 'package:zikirce/features/ezber/data/hifz_store_repository.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_models.dart';
import 'package:zikirce/features/ezber/domain/hifz_recitation_matcher.dart';
import 'package:zikirce/features/ezber/domain/hifz_refik_models.dart';
import 'package:zikirce/features/ezber/presentation/screens/hifz_digital_hoca_screen.dart';
import 'package:zikirce/features/ezber/presentation/screens/hifz_refik_circle_screen.dart';

class _FakeArabicSttEngine implements ArabicSttEngine {
  final StreamController<ArabicSttEvent> _controller =
      StreamController<ArabicSttEvent>.broadcast();
  bool started = false;
  bool stopped = false;

  @override
  Stream<ArabicSttEvent> get events => _controller.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> startListening({String locale = 'ar-SA'}) async {
    started = true;
    _controller.add(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'listening'));
    return true;
  }

  @override
  Future<void> stopListening() async {
    stopped = true;
    _controller.add(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'ended'));
  }

  @override
  Future<void> cancel() async {
    stopped = true;
  }

  void emitTranscript(String text, {bool isFinal = false}) {
    _controller.add(
      ArabicSttEvent(
        type: isFinal ? ArabicSttEventType.finalResult : ArabicSttEventType.partial,
        text: text,
      ),
    );
  }

  @override
  void dispose() {
    _controller.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Hifz Phase 4 Dijital Hoca & Refik Circle Tests', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('HifzRecitationMatcher normalizes diacritics, alef forms, and Uthmani aliases', () {
      const uthmani = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ﴿١﴾';
      const sttForm = 'بسم الله الرحمان الرحيم';

      expect(
        HifzRecitationMatcher.normalizeQuranicArabic(uthmani),
        HifzRecitationMatcher.normalizeQuranicArabic(sttForm),
      );
      expect(HifzRecitationMatcher.wordSimilarity('الْعَالَمِينَ', 'العلمين'), 1.0);
    });

    test('HifzRecitationMatcher evaluates exact match vs skipped ayah mistakes', () {
      final verses = [
        QuranAyatModel(
          id: 1,
          sureId: 112,
          ayetId: 1,
          ayetNumber: '1',
          ayetText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
          page: 604,
        ),
        QuranAyatModel(
          id: 2,
          sureId: 112,
          ayetId: 2,
          ayetNumber: '2',
          ayetText: 'اللَّهُ الصَّمَدُ',
          page: 604,
        ),
      ];

      final perfect = HifzRecitationMatcher.evaluate(
        verses: verses,
        transcript: 'قل هو الله احد الله الصمد',
        isFinalEvaluation: true,
      );
      expect(perfect.accuracyPercent, 100.0);
      expect(perfect.missedCount, 0);
      expect(perfect.mistakeAyahs, isEmpty);
      expect(perfect.suggestedGrade, HifzReviewGrade.easy);

      final skipped = HifzRecitationMatcher.evaluate(
        verses: verses,
        transcript: 'قل هو الله الصمد',
        isFinalEvaluation: true,
      );
      expect(skipped.missedCount, greaterThanOrEqualTo(1));
      expect(skipped.mistakeAyahs, contains(1));
      expect(skipped.suggestedGrade, isNot(HifzReviewGrade.easy));
    });

    test('HifzRefikCodec parses zikirce://refik invite from prose & resolves deep link', () {
      final inviteUri = HifzRefikCodec.buildInviteUri(
        name: 'Ahmet Hoca',
        role: HifzRefikRole.hoca,
        currentPage: 590,
        memorizedCount: 24,
        streakDays: 12,
        retentionPercent: 94,
      );
      final whatsappMsg = 'Hafızlık halkasına katıl:\n$inviteUri\nHayırlı dersler.';

      final parsed = HifzRefikCodec.parseInviteInput(whatsappMsg);
      expect(parsed, isNotNull);
      expect(parsed!.name, 'Ahmet Hoca');
      expect(parsed.role, HifzRefikRole.hoca);
      expect(parsed.currentPage, 590);
      expect(parsed.memorizedCount, 24);
      expect(parsed.streakDays, 12);
      expect(parsed.retentionPercent, 94);

      final intent = AppDeepLinkRouter.resolveWidgetUri(Uri.parse(inviteUri));
      expect(intent, isNotNull);
      expect(intent!.pushRoute, '/ezber');
    });

    test('HifzRefikRepository persists members and Arz sessions per sessionId', () async {
      const repo = HifzRefikRepository();
      var state = const HifzRefikState(myDisplayName: 'Talha');
      state = HifzRefikRepository.upsertMember(
        state,
        HifzRefikMember(
          id: 'm1',
          name: 'Zeynep Refik',
          role: HifzRefikRole.refik,
          currentPage: 585,
          lastSyncedAt: DateTime(2026, 12, 5),
        ),
      );
      state = HifzRefikRepository.addArzSession(
        state,
        HifzArzSession(
          id: 'a1',
          refikId: 'm1',
          refikName: 'Zeynep Refik',
          pageNumber: 585,
          stageLabel: 'Ham',
          createdAt: DateTime(2026, 12, 5),
        ),
      );
      await repo.save('sess_1', state);

      final reloaded = await repo.load('sess_1');
      expect(reloaded.myDisplayName, 'Talha');
      expect(reloaded.members.length, 1);
      expect(reloaded.members.first.name, 'Zeynep Refik');
      expect(reloaded.arzHistory.length, 1);
      expect(reloaded.arzHistory.first.pageNumber, 585);
    });

    testWidgets('HifzDigitalHocaScreen evaluates live STT transcript and saves FSRS review',
        (tester) async {
      final fakeStt = _FakeArabicSttEngine();
      final sampleVerses = [
        QuranAyatModel(
          id: 1,
          sureId: 112,
          ayetId: 1,
          ayetNumber: '1',
          ayetText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
          page: 604,
        ),
        QuranAyatModel(
          id: 2,
          sureId: 112,
          ayetId: 2,
          ayetNumber: '2',
          ayetText: 'اللَّهُ الصَّمَدُ',
          page: 604,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
          ],
          child: MaterialApp(
            home: HifzDigitalHocaScreen(
              pageNumber: 604,
              sttEngineOverride: fakeStt,
              initialVersesOverride: sampleVerses,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('digital_hoca_mic_btn')));
      await tester.pump();
      expect(fakeStt.started, isTrue);

      fakeStt.emitTranscript('قل هو الله احد الله الصمد', isFinal: true);
      await tester.pumpAndSettle();
      expect(find.text('%100'), findsOneWidget);

      await tester.tap(find.byKey(const Key('digital_hoca_finish_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Arz Değerlendirmesi • %100'), findsOneWidget);

      await tester.tap(find.byKey(const Key('digital_hoca_save_fsrs_btn')));
      await tester.pumpAndSettle();

      final snap = await const HifzStoreRepository().loadSnapshot(UserSession.defaultSessionId);
      expect(snap.fsrsStates[604]?.lastGrade, HifzReviewGrade.easy);

      fakeStt.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('HifzRefikCircleScreen adds companion via invite code and approves Arz session',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
          ],
          child: const MaterialApp(home: HifzRefikCircleScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_add_refik_btn')));
      await tester.pumpAndSettle();

      final invite = HifzRefikCodec.buildInviteUri(
        name: 'Bilal Hoca',
        role: HifzRefikRole.hoca,
        currentPage: 582,
        memorizedCount: 40,
        streakDays: 14,
        retentionPercent: 96,
      );
      await tester.enterText(find.byKey(const Key('refik_invite_code_input')), invite);
      await tester.tap(find.byKey(const Key('refik_add_from_code_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Bilal Hoca'), findsOneWidget);

      await tester.tap(find.text('Ders Dinlet'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('refik_send_arz_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Dinletme Bekliyor'), findsOneWidget);

      final approveBtn = find.text('✓ Onaylandı');
      await tester.ensureVisible(approveBtn);
      await tester.tap(approveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Onaylandı ✓'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
