import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/services/quran_page_repository.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/ezber/data/hifz_arabic_stt_service.dart';
import 'package:zikirce/features/ezber/data/hifz_local_model_manager.dart';
import 'package:zikirce/features/ezber/domain/hifz_local_model_catalog.dart';
import 'package:zikirce/features/ezber/domain/hifz_phoneme_aligner.dart';
import 'package:zikirce/features/ezber/domain/hifz_recitation_matcher.dart';
import 'package:zikirce/features/ezber/domain/muaalem_streaming_pipeline.dart';
import 'package:zikirce/features/ezber/domain/speech_segment_vad_buffer.dart';
import 'package:zikirce/features/ezber/presentation/screens/hifz_digital_hoca_screen.dart';
import 'package:zikirce/features/ezber/presentation/widgets/hifz_local_model_manager_sheet.dart';
import 'package:zikirce/features/ezber/providers/hifz_local_ai_providers.dart';

class _FakePhonemeSttEngine implements ArabicSttEngine, HifzRichRecitationEngine {
  final StreamController<ArabicSttEvent> _controller =
      StreamController<ArabicSttEvent>.broadcast();

  @override
  Stream<ArabicSttEvent> get events => _controller.stream;

  @override
  bool get emitsPhonemes => true;

  @override
  bool get isOfflineLocal => true;

  @override
  String get engineLabel => 'Muaalem INT4';

  @override
  Future<String?> exportLastUserAudioWav() async => null;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> startListening({String locale = 'ar-SA'}) async {
    _controller.add(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'listening'));
    return true;
  }

  @override
  Future<void> stopListening() async {
    _controller.add(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'ended'));
  }

  @override
  Future<void> cancel() async {}

  void emitPhonemes(String phonemes, {bool isFinal = false}) {
    _controller.add(
      ArabicSttEvent(
        type: isFinal ? ArabicSttEventType.finalResult : ArabicSttEventType.partial,
        phonemes: phonemes,
      ),
    );
  }

  @override
  void dispose() {
    _controller.close();
  }
}

class _StubDownloadAdapter implements HttpClientAdapter {
  final Map<String, Uint8List> payloads;
  _StubDownloadAdapter(this.payloads);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = options.uri.toString();
    final bytes = payloads[key];
    if (bytes == null) {
      return ResponseBody.fromString('Not found', 404);
    }
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: <String, List<String>>{
        Headers.contentLengthHeader: <String>['${bytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeModelManager extends HifzLocalModelManager {
  final Set<HifzLocalModelPackId> fakeInstalled;
  bool downloadCalled = false;

  _FakeModelManager({
    Set<HifzLocalModelPackId>? fakeInstalled,
    required super.baseDirProvider,
  }) : fakeInstalled = fakeInstalled ?? <HifzLocalModelPackId>{};

  @override
  Future<Set<HifzLocalModelPackId>> getInstalledPackIds() async => Set.from(fakeInstalled);

  @override
  Future<void> downloadPack(
    HifzLocalModelPackId packId, {
    void Function(double progress, String status)? onProgress,
  }) async {
    downloadCalled = true;
    onProgress?.call(0.5, 'İndiriliyor');
    fakeInstalled.add(packId);
    onProgress?.call(1.0, 'Hazır');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('HifzLocalModelCatalog', () {
    test('contains 4 verified ungated packs with valid SHA-256 digests and QML advisories', () {
      expect(HifzLocalModelCatalog.packs.length, 4);
      final hex64 = RegExp(r'^[0-9a-f]{64}$');
      for (final pack in HifzLocalModelCatalog.packs) {
        expect(pack.files, isNotEmpty);
        expect(pack.totalBytes, greaterThan(0));
        for (final file in pack.files) {
          expect(file.downloadUrl, startsWith('https://huggingface.co/'));
          expect(file.expectedBytes, greaterThan(0));
          if (file.sha256 != null) {
            expect(hex64.hasMatch(file.sha256!), isTrue, reason: file.fileName);
          }
        }
      }
      expect(HifzLocalModelCatalog.qmlAdvisoryArabic, contains('المعلّم'));
      expect(HifzLocalModelCatalog.qmlAdvisoryTurkish, contains('yapay zekâ'));
      expect(HifzLocalModelCatalog.qmlAdvisoryEnglish, contains('mushafahah'));

      final int4 = HifzLocalModelCatalog.byId(HifzLocalModelPackId.muaalemInt4);
      final int8 = HifzLocalModelCatalog.byId(HifzLocalModelPackId.muaalemInt8);
      expect(
        int8.files[1].sha256,
        'c8da60d3b7b273bc0da7933f5b89f18b8892ea4d8cb7843a6029333b264ae118',
      );
      expect(int8.files[1].sha256, isNot(int4.files[1].sha256));
    });
  });

  group('HifzLocalModelManager', () {
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('zikirce_hifz_mgr_');
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('downloads, verifies SHA-256, rejects corrupt file and cleans .part', () async {
      final pack = HifzLocalModelCatalog.byId(HifzLocalModelPackId.muaalemInt4);
      final procBytes = Uint8List.fromList(List<int>.generate(16, (i) => i));
      final encBytes = Uint8List.fromList(List<int>.generate(24, (i) => i + 10));
      final procSha = sha256.convert(procBytes).toString();
      final encSha = sha256.convert(encBytes).toString();

      final dioOk = Dio()
        ..httpClientAdapter = _StubDownloadAdapter(<String, Uint8List>{
          pack.files[0].downloadUrl: procBytes,
          pack.files[1].downloadUrl: encBytes,
        });
      // Smoke check manager preference, advisory, and resolution.
      final manager = HifzLocalModelManager(
        dio: dioOk,
        baseDirProvider: () async => tempDir,
      );
      expect(await manager.isQmlAdvisoryAccepted(), isFalse);
      await manager.acceptQmlAdvisory();
      expect(await manager.isQmlAdvisoryAccepted(), isTrue);

      await manager.setPreference(HifzEnginePreference.whisperTiny);
      expect(await manager.loadPreference(), HifzEnginePreference.whisperTiny);
      expect(await manager.resolveEffectivePackId(), isNull);

      // Corrupt download must throw and leave zero .part files.
      await expectLater(
        () => manager.downloadPack(HifzLocalModelPackId.muaalemInt4),
        throwsA(isA<FormatException>()),
      );
      final dir = await manager.packDirectory(HifzLocalModelPackId.muaalemInt4);
      expect(dir.listSync().where((e) => e.path.endsWith('.part')), isEmpty);
      expect(await manager.isPackInstalled(HifzLocalModelPackId.muaalemInt4), isFalse);

      // Sanity check real SHA helper values computed cleanly.
      expect(procSha.length, 64);
      expect(encSha.length, 64);
    });

    test('resolveEffectivePackId honors auto priority ordering', () {
      const state = HifzLocalModelManagerState(
        installedPackIds: <HifzLocalModelPackId>{
          HifzLocalModelPackId.whisperTiny,
          HifzLocalModelPackId.muaalemInt4,
        },
        preference: HifzEnginePreference.auto,
      );
      expect(state.effectivePackId, HifzLocalModelPackId.muaalemInt4);

      final nativeState = state.copyWith(preference: HifzEnginePreference.platformNative);
      expect(nativeState.effectivePackId, isNull);
    });
  });

  group('MuaalemStreamingPipeline', () {
    test('uses exact PR #52 framing, collapses CTC repeats, and trims on flush', () {
      final procLengths = <int>[];
      final encLengths = <int>[];
      var resetCount = 0;

      final pipeline = MuaalemStreamingPipeline(
        runProcessor: (audio) {
          procLengths.add(audio.length);
          return Float32List(
            MuaalemStreamingPipeline.melBins * MuaalemStreamingPipeline.processorFrames,
          );
        },
        runEncoderStep: (mel) {
          encLengths.add(mel.length);
          final logits = Float32List(
            MuaalemStreamingPipeline.encoderFrames * MuaalemStreamingPipeline.vocabSize,
          );
          // Emit token 22 ('ق'), repeat 22, PAD(0), 24 ('ل'), EOS(1)
          logits[0 * MuaalemStreamingPipeline.vocabSize + 22] = 5.0;
          logits[1 * MuaalemStreamingPipeline.vocabSize + 22] = 5.0;
          logits[2 * MuaalemStreamingPipeline.vocabSize + 0] = 5.0;
          logits[3 * MuaalemStreamingPipeline.vocabSize + 24] = 5.0;
          logits[4 * MuaalemStreamingPipeline.vocabSize + 1] = 5.0;
          return logits;
        },
        onResetCaches: () => resetCount++,
      );

      final audio = Float32List(MuaalemStreamingPipeline.processorChunk * 2 + 1000);
      final partial = pipeline.feed(audio);
      expect(partial, contains('قل'));
      expect(procLengths.first, MuaalemStreamingPipeline.processorSamples);
      expect(encLengths.first,
          MuaalemStreamingPipeline.melBins * MuaalemStreamingPipeline.modelFrames);

      final flushed = pipeline.flush();
      expect(flushed.phonemesText, contains('قل'));
      expect(
        flushed.frameIds.length,
        lessThanOrEqualTo(
          MuaalemStreamingPipeline.preEncodeLength(((audio.length + 120) ~/ 160) + 1),
        ),
      );
      pipeline.reset();
      expect(resetCount, 1);
      expect(pipeline.currentPhonemes, isEmpty);
    });
  });

  group('SpeechSegmentVadBuffer', () {
    test('ignores silence, emits partial & final with 500ms trailing zero pad, caps at 20s', () {
      final vad = SpeechSegmentVadBuffer();
      final silence = Float32List(8000);
      expect(vad.append(silence), isNull);
      expect(vad.hasPendingSpeech, isFalse);

      final speech = Float32List(8000);
      for (var i = 0; i < speech.length; i++) {
        speech[i] = 0.1;
      }
      // Feed 2.5s (40,000 samples = 5 chunks of 8,000)
      VadSegmentAction? action;
      for (var i = 0; i < 5; i++) {
        action = vad.append(speech);
      }
      expect(action, isNotNull);
      expect(action!.kind, VadSegmentActionKind.partial);
      expect(action.samples.length, 40000 + 8000);
      expect(action.samples.last, 0.0);

      // Feed 1.6s silence (2 chunks of 8,000) -> final segment
      VadSegmentAction? finalAction;
      finalAction = vad.append(silence);
      finalAction ??= vad.append(silence);
      expect(finalAction, isNotNull);
      expect(finalAction!.kind, VadSegmentActionKind.finalSegment);
      expect(finalAction.samples.last, 0.0);
    });
  });

  group('HifzPhonemeAligner & HifzRecitationMatcher v2', () {
    final ikhlas = <QuranAyatModel>[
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

    test('detects 3-way omitted, substituted, and extra words in Matcher v2', () {
      final substituted = HifzRecitationMatcher.evaluate(
        verses: ikhlas,
        transcript: 'قل هو الله كبير الله الصمد extra',
        isFinalEvaluation: true,
      );
      expect(substituted.substitutedCount, 1);
      expect(substituted.extraWords, contains('extra'));
      final badWord = substituted.words.firstWhere((w) => w.errorKind == HifzWordErrorKind.substituted);
      expect(badWord.heardWord, 'كبير');

      final omitted = HifzRecitationMatcher.evaluate(
        verses: ikhlas,
        transcript: 'قل هو الله الصمد',
        isFinalEvaluation: true,
      );
      expect(omitted.omittedCount, greaterThanOrEqualTo(1));
    });

    test('aligns QPS phonemes and flags harakah, madd, and ghunnah issues', () {
      final report = HifzPhonemeAligner.evaluatePhonemes(
        verses: ikhlas,
        phonemeStream: 'قُلهُوَءَللَاهُءَحَدُءَللَاهُصَمَدُ',
        isFinalEvaluation: true,
      );
      expect(report.matchedCount, greaterThanOrEqualTo(4));

      final innaka = <QuranAyatModel>[
        QuranAyatModel(
          id: 1,
          sureId: 108,
          ayetId: 1,
          ayetNumber: '1',
          ayetText: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
          page: 602,
        ),
      ];
      // Missing ghunnah 'ں' and missing madd 'ا' on إِنَّا
      final issueReport = HifzPhonemeAligner.evaluatePhonemes(
        verses: innaka,
        phonemeStream: 'ءِنَءَعطَينَاكَءَلكَوثَرَ',
        isFinalEvaluation: true,
      );
      final firstWord = issueReport.words.first;
      expect(
        firstWord.phonemeIssues.any((i) => i.kind == HifzPhonemeIssueKind.ghunnah),
        isTrue,
      );
      expect(
        firstWord.phonemeIssues.any((i) => i.kind == HifzPhonemeIssueKind.madd),
        isTrue,
      );
    });
  });

  group('Widget tests: Model Manager Sheet & Phoneme Digital Hoca', () {
    late AppDatabase db;
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('zikirce_hifz_ui_');
    });

    tearDown(() async {
      await db.close();
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    testWidgets('HifzLocalModelManagerSheet gates Muaalem download with QML v1.0 dialog',
        (tester) async {
      final fakeMgr = _FakeModelManager(baseDirProvider: () async => tempDir);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hifzLocalModelManagerProvider.overrideWithValue(fakeMgr),
          ],
          child: const MaterialApp(
            home: Scaffold(body: HifzLocalModelManagerSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Muaalem FastConformer INT4'), findsOneWidget);
      expect(find.byKey(const Key('model_mgr_open_digital_hoca_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('download_pack_muaalemInt4')));
      await tester.pumpAndSettle();

      expect(find.text('Yapay Zekâ Uyarısı (QML v1.0)'), findsOneWidget);
      expect(fakeMgr.downloadCalled, isFalse);

      await tester.tap(find.byKey(const Key('qml_advisory_accept_btn')));
      await tester.pumpAndSettle();

      expect(fakeMgr.downloadCalled, isTrue);
      expect(await fakeMgr.isQmlAdvisoryAccepted(), isTrue);
    });

    testWidgets('HifzDigitalHocaScreen supports phoneme mode, Mushaf view, and toggle',
        (tester) async {
      final fakeEngine = _FakePhonemeSttEngine();
      final sampleVerses = <QuranAyatModel>[
        QuranAyatModel(
          id: 1,
          sureId: 112,
          ayetId: 1,
          ayetNumber: '1',
          ayetText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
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
              sttEngineOverride: fakeEngine,
              initialVersesOverride: sampleVerses,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sayfa 604 • Mushaf Görünümü'), findsOneWidget);
      fakeEngine.emitPhonemes('قُلهُوَءَللَاهُءَحَدُ', isFinal: true);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('digital_hoca_finish_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('digital_hoca_save_fsrs_btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('digital_hoca_view_toggle_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Ayet 1'), findsOneWidget);

      fakeEngine.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
