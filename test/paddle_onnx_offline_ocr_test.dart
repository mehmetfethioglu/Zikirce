import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahrir/features/reader/domain/content_block.dart';
import 'package:tahrir/features/reader/domain/ocr_precision_profile.dart';
import 'package:tahrir/features/reader/domain/paddle_ocr_models.dart';
import 'package:tahrir/features/reader/engine/ocr_proofreader_engine.dart';
import 'package:tahrir/features/reader/services/native_document_restorer.dart';
import 'package:tahrir/features/reader/services/paddle_ocr_model_manager.dart';
import 'package:tahrir/features/reader/services/reader_prefetch_queue.dart';
import 'package:tahrir/features/reader/services/scanned_pdf_ocr_service.dart';

class _FakePaddleOnnxGateway implements PaddleOnnxOcrGateway {
  final bool available;
  final PaddlePageOcrOutput output;

  const _FakePaddleOnnxGateway({
    this.available = true,
    required this.output,
  });

  @override
  Future<bool> isRuntimeAvailable() async => available;

  @override
  Future<PaddlePageOcrOutput> recognizePage({
    required PaddleModelPaths modelPaths,
    required String imagePath,
    double layoutScoreThreshold = 0.35,
    OcrPrecisionProfile? precisionProfile,
  }) async {
    return output;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PaddleOcrModelManager Tests', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('tahrir_paddle_mgr_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    List<PaddleOcrAssetSpec> buildSpecsForPayloads(Map<String, List<int>> data) {
      return data.entries.map((entry) {
        final hash = sha256.convert(entry.value).toString();
        return PaddleOcrAssetSpec(
          id: entry.key,
          fileName: '${entry.key}.bin',
          downloadUrl: 'https://example.com/${entry.key}.bin',
          expectedBytes: entry.value.length,
          expectedSha256: hash,
        );
      }).toList();
    }

    test('downloads, verifies SHA-256, resolves model paths, and clears cleanly',
        () async {
      final payloads = <String, List<int>>{
        'layout': utf8.encode('fake-layout-onnx-bytes'),
        'det': utf8.encode('fake-det-onnx-bytes'),
        'latin_rec': utf8.encode('fake-latin-rec-bytes'),
        'latin_dict': utf8.encode("character_dict:\n  - a\n  - b\n"),
        'arabic_rec': utf8.encode('fake-arabic-rec-bytes'),
        'arabic_dict': utf8.encode("character_dict:\n  - ا\n  - ب\n"),
      };
      final specs = buildSpecsForPayloads(payloads);

      final manager = PaddleOcrModelManager(
        specs: specs,
        rootDirectoryProvider: () async => tempDir,
        downloader: (url, targetPartFile, onChunk) async {
          final key = url.pathSegments.last.replaceAll('.bin', '');
          final bytes = payloads[key]!;
          await targetPartFile.writeAsBytes(bytes, flush: true);
          onChunk(bytes.length);
        },
      );
      addTearDown(manager.dispose);

      expect(await manager.areAllModelsReady(), isFalse);
      expect(await manager.getModelPathsIfReady(), isNull);

      final ok = await manager.ensureModelsDownloaded();
      expect(ok, isTrue);
      expect(
        manager.stateNotifier.value.status,
        equals(PaddleOcrDownloadStatus.ready),
      );
      expect(await manager.areAllModelsReady(), isTrue);

      final paths = await manager.getModelPathsIfReady();
      expect(paths, isNotNull);
      expect(File(paths!.layoutModelPath).existsSync(), isTrue);
      expect(File(paths.arabicDictPath).existsSync(), isTrue);

      await manager.clearDownloadedModels();
      expect(await manager.areAllModelsReady(), isFalse);
      expect(
        manager.stateNotifier.value.status,
        equals(PaddleOcrDownloadStatus.notDownloaded),
      );
    });

    test('rejects tampered bytes failing SHA-256 and cleans up .part file',
        () async {
      final payloads = <String, List<int>>{
        'layout': utf8.encode('valid-layout-bytes'),
        'det': utf8.encode('valid-det-bytes'),
      };
      final specs = buildSpecsForPayloads(payloads);

      final manager = PaddleOcrModelManager(
        specs: specs,
        rootDirectoryProvider: () async => tempDir,
        downloader: (url, targetPartFile, onChunk) async {
          final key = url.pathSegments.last.replaceAll('.bin', '');
          final bytes = key == 'det'
              ? utf8.encode('tampered-det-by') // same length, wrong SHA-256
              : payloads[key]!;
          await targetPartFile.writeAsBytes(bytes, flush: true);
          onChunk(bytes.length);
        },
      );
      addTearDown(manager.dispose);

      final ok = await manager.ensureModelsDownloaded();
      expect(ok, isFalse);
      expect(
        manager.stateNotifier.value.status,
        equals(PaddleOcrDownloadStatus.failed),
      );

      final modelsDir = await manager.resolveModelsDirectory();
      final detPart = File('${modelsDir.path}${Platform.pathSeparator}det.bin.part');
      expect(detPart.existsSync(), isFalse);
    });
  });

  group('PaddleLayoutPostProcessor Tests', () {
    test('parseCharacterDictFromYaml extracts Turkish, Arabic, and quoted characters',
        () {
      const yaml = """
PostProcess:
  name: CTCLabelDecode
  character_dict:
  - '0'
  - ''''
  - '"'
  - ğ
  - ş
  - ı
  - İ
  - â
  - ا
  - ب
  - ' '
OtherSection:
  key: value
""";
      final dict = PaddleLayoutPostProcessor.parseCharacterDictFromYaml(yaml);
      expect(dict, containsAll(['0', "'", '"', 'ğ', 'ş', 'ı', 'İ', 'â', 'ا', 'ب', ' ']));
    });

    test('predReverseArabic restores RTL Arabic order while keeping embedded digits',
        () {
      expect(
        PaddleLayoutPostProcessor.predReverseArabic('مالسلا'),
        equals('السلام'),
      );
      final mixed = PaddleLayoutPostProcessor.predReverseArabic('2674 ملسم');
      expect(mixed, equals('مسلم 2674'));
    });

    test(
        'orderLayoutBoxesForReadingFlow sorts dual-column layout and assembleBlocks handles headers, footnotes, and visuals',
        () {
      const output = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.93,
        layoutBoxes: [
          PaddleLayoutBox(
            classId: 13, // header
            category: PaddleLayoutCategory.header,
            score: 0.95,
            bounds: Rect.fromLTRB(100, 20, 900, 60),
          ),
          PaddleLayoutBox(
            classId: 11, // doc_title
            category: PaddleLayoutCategory.docTitle,
            score: 0.94,
            bounds: Rect.fromLTRB(100, 80, 900, 140),
          ),
          PaddleLayoutBox(
            classId: 2, // right column text (intentionally listed before left)
            category: PaddleLayoutCategory.text,
            score: 0.91,
            bounds: Rect.fromLTRB(530, 180, 920, 480),
          ),
          PaddleLayoutBox(
            classId: 2, // left column text
            category: PaddleLayoutCategory.text,
            score: 0.92,
            bounds: Rect.fromLTRB(80, 180, 470, 480),
          ),
          PaddleLayoutBox(
            classId: 8, // table
            category: PaddleLayoutCategory.table,
            score: 0.89,
            bounds: Rect.fromLTRB(100, 520, 900, 760),
          ),
          PaddleLayoutBox(
            classId: 12, // footnote
            category: PaddleLayoutCategory.footnote,
            score: 0.88,
            bounds: Rect.fromLTRB(80, 1180, 920, 1300),
          ),
          PaddleLayoutBox(
            classId: 15, // footer
            category: PaddleLayoutCategory.footer,
            score: 0.90,
            bounds: Rect.fromLTRB(450, 1330, 550, 1380),
          ),
        ],
        lines: [
          PaddleRecognizedLine(
            text: 'İSLAM ÂDÂBI 24',
            confidence: 0.96,
            bounds: Rect.fromLTRB(350, 25, 650, 55),
          ),
          PaddleRecognizedLine(
            text: 'Birinci Bölüm: Selamlaşma',
            confidence: 0.95,
            bounds: Rect.fromLTRB(200, 90, 800, 130),
          ),
          PaddleRecognizedLine(
            text: 'Sağ sütun devam cümlesidir.',
            confidence: 0.92,
            bounds: Rect.fromLTRB(540, 200, 900, 240),
          ),
          PaddleRecognizedLine(
            text: 'Sol sütun ilk paragraf-',
            confidence: 0.94,
            bounds: Rect.fromLTRB(90, 200, 460, 240),
          ),
          PaddleRecognizedLine(
            text: 'tır ve devam eder.',
            confidence: 0.93,
            bounds: Rect.fromLTRB(90, 250, 460, 290),
          ),
          PaddleRecognizedLine(
            text: '[1] Buhârî, İsti’zân, 1.',
            confidence: 0.91,
            bounds: Rect.fromLTRB(90, 1200, 700, 1240),
          ),
          PaddleRecognizedLine(
            text: '24',
            confidence: 0.98,
            bounds: Rect.fromLTRB(480, 1340, 520, 1370),
          ),
        ],
      );

      final assembled = PaddleLayoutPostProcessor.assembleBlocks(
        output: output,
        opticalAlphaMaskPath: '/tmp/mask_p0.png',
      );

      expect(assembled.hasVisualOrArabic, isTrue);
      // Header & footer text must be stripped
      expect(assembled.rawText.contains('İSLAM ÂDÂBI 24'), isFalse);

      // Expected block sequence: Heading -> Left Column -> Right Column -> Optical Table
      expect(assembled.blocks.length, equals(4));
      final heading = assembled.blocks[0] as TextBlock;
      expect(heading.isHeading, isTrue);
      expect(heading.text, equals('Birinci Bölüm: Selamlaşma'));

      final leftCol = assembled.blocks[1] as TextBlock;
      expect(leftCol.text, equals('Sol sütun ilk paragraftır ve devam eder.'));

      final rightCol = assembled.blocks[2] as TextBlock;
      expect(rightCol.text, equals('Sağ sütun devam cümlesidir.'));

      final tableBlock = assembled.blocks[3] as OpticalInkBlock;
      expect(tableBlock.alphaMaskPath, equals('/tmp/mask_p0.png'));

      expect(assembled.footnotes.length, equals(1));
      expect(assembled.footnotes.first.key, equals('1'));
      expect(assembled.footnotes.first.content, contains('Buhârî'));
    });

    test('assembleBlocks strips stray top/bottom running headers and page numbers outside layout boxes',
        () {
      const output = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.92,
        layoutBoxes: [
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.91,
            bounds: Rect.fromLTRB(100, 180, 900, 1100),
          ),
        ],
        lines: [
          PaddleRecognizedLine(
            text: 'OSMANLI TARİHİ',
            confidence: 0.95,
            bounds: Rect.fromLTRB(350, 35, 650, 65),
          ),
          PaddleRecognizedLine(
            text: 'Gövde metni temiz paragraf satırıdır.',
            confidence: 0.94,
            bounds: Rect.fromLTRB(120, 220, 880, 260),
          ),
          PaddleRecognizedLine(
            text: '142',
            confidence: 0.98,
            bounds: Rect.fromLTRB(480, 1330, 520, 1360),
          ),
        ],
      );

      final assembled = PaddleLayoutPostProcessor.assembleBlocks(output: output);
      expect(assembled.rawText, contains('Gövde metni temiz paragraf satırıdır.'));
      expect(assembled.rawText.contains('OSMANLI TARİHİ'), isFalse);
      expect(assembled.rawText.contains('142'), isFalse);
    });
  });

  group('ScannedPdfOcrService Paddle ONNX Integration', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('tahrir_paddle_srv_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('tryProcessWithPaddleOnnx returns null safely when models are not downloaded',
        () async {
      final manager = PaddleOcrModelManager(
        rootDirectoryProvider: () async => tempDir,
      );
      addTearDown(manager.dispose);

      final service = ScannedPdfOcrService(
        paddleModelManager: manager,
        paddleOcrGateway: const _FakePaddleOnnxGateway(
          output: PaddlePageOcrOutput.empty(),
        ),
      );

      final result = await service.tryProcessWithPaddleOnnx(
        filePath: '/books/sample.pdf',
        pageIndex: 0,
        imagePath: '/tmp/page0.png',
        restoration: DocumentRestorationResult(
          width: 1000,
          height: 1400,
          detectedSkewDeg: 0.0,
          columnCount: 1,
          restoredPngBytes: Uint8List(0),
          alphaMaskPngBytes: Uint8List(0),
          lines: const [],
          wordBlobs: const [],
          usedNativeFfi: false,
        ),
      );

      expect(result, isNull);
    });

    test('tryProcessWithPaddleOnnx produces Zemberek-proofread blocks when models and gateway are ready',
        () async {
      final payloads = <String, List<int>>{
        'layout': utf8.encode('layout'),
        'det': utf8.encode('det'),
        'latin_rec': utf8.encode('latin_rec'),
        'latin_dict': utf8.encode("character_dict:\n  - a\n"),
        'arabic_rec': utf8.encode('arabic_rec'),
        'arabic_dict': utf8.encode("character_dict:\n  - ا\n"),
      };
      final specs = payloads.entries
          .map(
            (e) => PaddleOcrAssetSpec(
              id: e.key,
              fileName: '${e.key}.bin',
              downloadUrl: 'https://example.com/${e.key}.bin',
              expectedBytes: e.value.length,
              expectedSha256: sha256.convert(e.value).toString(),
            ),
          )
          .toList();

      final manager = PaddleOcrModelManager(
        specs: specs,
        rootDirectoryProvider: () async => tempDir,
        downloader: (url, partFile, onChunk) async {
          final key = url.pathSegments.last.replaceAll('.bin', '');
          await partFile.writeAsBytes(payloads[key]!, flush: true);
          onChunk(payloads[key]!.length);
        },
      );
      addTearDown(manager.dispose);
      expect(await manager.ensureModelsDownloaded(), isTrue);

      final service = ScannedPdfOcrService(
        paddleModelManager: manager,
        paddleOcrGateway: const _FakePaddleOnnxGateway(
          available: true,
          output: PaddlePageOcrOutput(
            imageWidth: 1000,
            imageHeight: 1400,
            averageConfidence: 0.94,
            layoutBoxes: [
              PaddleLayoutBox(
                classId: 2,
                category: PaddleLayoutCategory.text,
                score: 0.95,
                bounds: Rect.fromLTRB(60, 100, 940, 300),
              ),
            ],
            lines: [
              PaddleRecognizedLine(
                text: 'Bu kıtap çok değerli bir eserdir.',
                confidence: 0.94,
                bounds: Rect.fromLTRB(80, 120, 900, 160),
              ),
            ],
          ),
        ),
      );

      final result = await service.tryProcessWithPaddleOnnx(
        filePath: 'sample://test_paddle',
        pageIndex: 0,
        imagePath: '/tmp/page0.png',
        restoration: DocumentRestorationResult(
          width: 1000,
          height: 1400,
          detectedSkewDeg: 0.0,
          columnCount: 1,
          restoredPngBytes: Uint8List(0),
          alphaMaskPngBytes: Uint8List(0),
          lines: const [],
          wordBlobs: const [],
          usedNativeFfi: false,
        ),
      );

      expect(result, isNotNull);
      expect(result!.ocrEngine, equals('paddle_onnx_v5'));
      expect(result.blocks, isNotEmpty);
      final textBlock = result.blocks.first as TextBlock;
      expect(textBlock.text, equals('Bu kitap çok değerli bir eserdir.'));
    });

    test('OcrProofreaderEngine repairs rı/ri->n and m->ın/in confusions while preserving valid Turkish words',
        () {
      const sampleBlocks = [
        TextBlock(
          text: 'Bütürı insarı zamarı içinde kitabm arasmda ve hakkmda sarı yarı deri geri durdu; hayatım ve kitabım sağlamdır.',
        ),
      ];
      final res = OcrProofreaderEngine.proofreadBlocks(sampleBlocks);
      final text = (res.blocks.first as TextBlock).text;

      expect(text, contains('Bütün insan zaman içinde kitabın arasında ve hakkında'));
      expect(text, contains('sarı yarı deri geri'));
      expect(text, contains('hayatım ve kitabım'));
    });

    test('ReaderPrefetchQueue cancelPending aborts delayed neighbor prefetch cleanly',
        () async {
      final loaded = <int>[];
      final queue = ReaderPrefetchQueue(
        loadPage: (p) async {
          loaded.add(p);
        },
      );
      addTearDown(queue.dispose);

      final fut = queue.prioritizeNeighbors(
        activePage: 2,
        totalPages: 10,
        initialDelay: const Duration(milliseconds: 120),
      );
      queue.cancelPending();
      await fut;

      expect(loaded, isEmpty);
    });
  });
}
