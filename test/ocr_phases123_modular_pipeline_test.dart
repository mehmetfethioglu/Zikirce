import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tahrir/features/reader/domain/content_block.dart';
import 'package:tahrir/features/reader/domain/ocr_precision_profile.dart';
import 'package:tahrir/features/reader/domain/paddle_ocr_models.dart';
import 'package:tahrir/features/reader/engine/paddle_layout_reflow_assembler.dart';
import 'package:tahrir/features/reader/services/native_document_restorer.dart';
import 'package:tahrir/features/reader/services/paddle_hybrid_ocr_coordinator.dart';
import 'package:tahrir/features/reader/services/paddle_ocr_model_manager.dart';
import 'package:tahrir/features/reader/services/scanned_pdf_ocr_service.dart';
import 'package:tahrir/features/reader/services/tesseract_line_verifier.dart';
import 'package:tahrir/features/reader/services/tesseract_model_manager.dart';

class _RecordingPaddleGateway implements PaddleOnnxOcrGateway {
  final PaddlePageOcrOutput output;
  OcrPrecisionProfile? lastProfile;

  _RecordingPaddleGateway(this.output);

  @override
  Future<bool> isRuntimeAvailable() async => true;

  @override
  Future<PaddlePageOcrOutput> recognizePage({
    required PaddleModelPaths modelPaths,
    required String imagePath,
    double layoutScoreThreshold = 0.35,
    OcrPrecisionProfile? precisionProfile,
  }) async {
    lastProfile = precisionProfile;
    return output;
  }
}

class _FakeTesseractVerifier implements OcrLineVerifierGateway {
  @override
  final bool isAvailable;
  final Map<String, TesseractLineResult> responsesByTaskId;
  TesseractLineVerificationRequest? lastRequest;

  _FakeTesseractVerifier({
    this.isAvailable = true,
    this.responsesByTaskId = const {},
  });

  @override
  Future<TesseractLineVerificationBatchResult> verifyPageLines(
    TesseractLineVerificationRequest request,
  ) async {
    lastRequest = request;
    return TesseractLineVerificationBatchResult(
      results: responsesByTaskId,
      usedNativeTesseract: true,
    );
  }
}

Uint8List _makeSolidPngBytes({int width = 800, int height = 1000}) {
  final image = img.Image(width, height);
  img.fill(image, img.getColor(255, 255, 255));
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Faz 1 — PaddleLayoutReflowAssembler', () {
    test('clusters fragmented horizontal boxes with Y-jitter strictly L-to-R and R-to-L',
        () {
      const output = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.91,
        layoutBoxes: [
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.92,
            bounds: Rect.fromLTRB(80, 150, 920, 420),
          ),
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.90,
            bounds: Rect.fromLTRB(120, 460, 880, 620),
          ),
        ],
        lines: [
          // Right fragment listed first and slightly higher (top: 198 vs 202)
          PaddleRecognizedLine(
            text: 'okunur.',
            confidence: 0.90,
            bounds: Rect.fromLTRB(510, 198, 700, 234),
          ),
          PaddleRecognizedLine(
            text: 'Bu satır',
            confidence: 0.92,
            bounds: Rect.fromLTRB(100, 202, 290, 238),
          ),
          PaddleRecognizedLine(
            text: 'soldan sağa',
            confidence: 0.91,
            bounds: Rect.fromLTRB(300, 200, 500, 236),
          ),
          // Arabic RTL visual-order CRNN fragments on the same row (right-most must come first)
          PaddleRecognizedLine(
            text: 'باتكلا',
            confidence: 0.89,
            bounds: Rect.fromLTRB(220, 502, 420, 542),
            isArabic: true,
          ),
          PaddleRecognizedLine(
            text: 'هللا مسب',
            confidence: 0.93,
            bounds: Rect.fromLTRB(500, 498, 780, 538),
            isArabic: true,
          ),
        ],
      );

      final assembled = PaddleLayoutReflowAssembler.assembleBlocks(output: output);
      expect(assembled.blocks.length, equals(2));
      expect(
        (assembled.blocks[0] as TextBlock).text,
        equals('Bu satır soldan sağa okunur.'),
      );
      final rtlBlock = assembled.blocks[1] as TextBlock;
      expect(rtlBlock.isArabic, isTrue);
      // Rightmost Arabic fragment appears before leftmost after predReverseArabic
      expect(rtlBlock.text, equals('بسم الله الكتاب'));
    });

    test('does not trigger false two-column split for a single small margin note', () {
      const output = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.92,
        layoutBoxes: [
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.94,
            bounds: Rect.fromLTRB(80, 180, 480, 760),
          ),
          // Single small note on right half below first block
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.85,
            bounds: Rect.fromLTRB(560, 400, 760, 460),
          ),
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.93,
            bounds: Rect.fromLTRB(80, 800, 480, 1100),
          ),
        ],
        lines: [
          PaddleRecognizedLine(
            text: 'Birinci paragraf.',
            confidence: 0.94,
            bounds: Rect.fromLTRB(90, 200, 450, 240),
          ),
          PaddleRecognizedLine(
            text: 'Kenar notu.',
            confidence: 0.88,
            bounds: Rect.fromLTRB(570, 410, 740, 445),
          ),
          PaddleRecognizedLine(
            text: 'İkinci paragraf.',
            confidence: 0.93,
            bounds: Rect.fromLTRB(90, 820, 450, 860),
          ),
        ],
      );

      final flow = PaddleLayoutReflowAssembler.orderLayoutBoxesForReadingFlow(
        output.layoutBoxes,
        1000,
        1400,
      );
      expect(flow.hasTwoColumns, isFalse);

      final assembled = PaddleLayoutReflowAssembler.assembleBlocks(output: output);
      expect(
        assembled.blocks.whereType<TextBlock>().map((b) => b.text).toList(),
        equals(['Birinci paragraf.', 'Kenar notu.', 'İkinci paragraf.']),
      );
    });

    test('deduplicates overlapping boxes and inserts leftover lines at true Y position',
        () {
      const output = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.90,
        layoutBoxes: [
          // High-score prose box
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.92,
            bounds: Rect.fromLTRB(100, 200, 900, 350),
          ),
          // Overlapping duplicate prose box
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.61,
            bounds: Rect.fromLTRB(110, 205, 890, 345),
          ),
          // Low-confidence bogus visual box overlapping prose (< 0.55)
          PaddleLayoutBox(
            classId: 1,
            category: PaddleLayoutCategory.image,
            score: 0.41,
            bounds: Rect.fromLTRB(100, 200, 900, 350),
          ),
          // Bottom prose box
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.91,
            bounds: Rect.fromLTRB(100, 700, 900, 900),
          ),
        ],
        lines: [
          PaddleRecognizedLine(
            text: 'Üst paragraf metni.',
            confidence: 0.93,
            bounds: Rect.fromLTRB(120, 220, 600, 260),
          ),
          // Leftover line situated vertically BETWEEN top and bottom boxes
          PaddleRecognizedLine(
            text: 'Arada kalan satır.',
            confidence: 0.89,
            bounds: Rect.fromLTRB(120, 480, 500, 520),
          ),
          PaddleRecognizedLine(
            text: 'Alt paragraf metni.',
            confidence: 0.92,
            bounds: Rect.fromLTRB(120, 720, 600, 760),
          ),
        ],
      );

      final assembled = PaddleLayoutReflowAssembler.assembleBlocks(
        output: output,
        opticalAlphaMaskPath: '/tmp/mask.png',
        visualMinScore: 0.55,
      );
      expect(assembled.blocks.whereType<OpticalInkBlock>(), isEmpty);
      expect(
        assembled.blocks.whereType<TextBlock>().map((b) => b.text).toList(),
        equals([
          'Üst paragraf metni.',
          'Arada kalan satır.',
          'Alt paragraf metni.',
        ]),
      );
    });
  });

  group('Faz 2 & Faz 3 — Coordinator & Precision Profiles', () {
    late Directory tempDir;
    late Directory tessDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('tahrir_phases123_');
      tessDir = Directory('${tempDir.path}/tessdata');
      await tessDir.create(recursive: true);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<TesseractModelManager> buildReadyTesseractManager() async {
      final turBytes = utf8.encode('fake-tur-model');
      final araBytes = utf8.encode('fake-ara-model');
      final specs = [
        TesseractModelSpec(
          langCode: 'tur',
          fileName: 'tur.traineddata',
          downloadUrl: 'https://example.com/tur.traineddata',
          expectedBytes: turBytes.length,
          expectedSha256: sha256.convert(turBytes).toString(),
        ),
        TesseractModelSpec(
          langCode: 'ara',
          fileName: 'ara.traineddata',
          downloadUrl: 'https://example.com/ara.traineddata',
          expectedBytes: araBytes.length,
          expectedSha256: sha256.convert(araBytes).toString(),
        ),
      ];
      final mgr = TesseractModelManager(
        specs: specs,
        rootDirectoryProvider: () async => tempDir,
        downloader: (url, partFile, onChunk) async {
          final bytes = url.path.contains('ara') ? araBytes : turBytes;
          await partFile.writeAsBytes(bytes, flush: true);
          onChunk(bytes.length);
        },
      );
      await mgr.ensureModelsDownloadedInBackground();
      return mgr;
    }

    test('OcrPrecisionProfile registry and storageKey parsing work safely', () {
      expect(OcrPrecisionMode.fromStorageKey(null), OcrPrecisionMode.balanced);
      expect(
        OcrPrecisionMode.fromStorageKey('unknown'),
        OcrPrecisionMode.balanced,
      );
      expect(
        OcrPrecisionMode.fromStorageKey('high_precision'),
        OcrPrecisionMode.highPrecision,
      );

      final bal = OcrPrecisionProfile.forMode(OcrPrecisionMode.balanced);
      final hq = OcrPrecisionProfile.forMode(OcrPrecisionMode.highPrecision);
      expect(bal.dbNetMaxSide, equals(1280));
      expect(hq.dbNetMaxSide, equals(1600));
      expect(hq.renderDpi, equals(300));
      expect(hq.useLosslessPng, isTrue);
      expect(hq.recoverMissedInk, isTrue);
      expect(hq.engineTag, equals('paddle_onnx_v5_hq'));
    });

    test('PaddleHybridOcrCoordinator upgrades suspicious lines and recovers skipped ink in highPrecision',
        () async {
      final tessMgr = await buildReadyTesseractManager();
      addTearDown(tessMgr.dispose);

      final pngBytes = _makeSolidPngBytes(width: 1000, height: 1400);
      final restoration = DocumentRestorationResult(
        width: 1000,
        height: 1400,
        detectedSkewDeg: 1.2,
        columnCount: 1,
        restoredPngBytes: pngBytes,
        alphaMaskPngBytes: Uint8List(0),
        lines: const [
          RestoredInkLine(
            x: 100,
            y: 520,
            width: 360,
            height: 36,
            columnIndex: 0,
            baselineY: 550,
            isParagraphStart: false,
          ),
        ],
        wordBlobs: const [],
        usedNativeFfi: false,
      );

      const paddleOut = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.78,
        layoutBoxes: [
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.92,
            bounds: Rect.fromLTRB(80, 120, 900, 620),
          ),
        ],
        lines: [
          PaddleRecognizedLine(
            text: 'Kitap ve sünnet yolu',
            confidence: 0.96,
            bounds: Rect.fromLTRB(100, 140, 600, 180),
          ),
          PaddleRecognizedLine(
            text: 'k1tap 0kuma usulü',
            confidence: 0.62,
            bounds: Rect.fromLTRB(100, 220, 600, 260),
          ),
        ],
      );

      final fakeVerifier = _FakeTesseractVerifier(
        isAvailable: true,
        responsesByTaskId: {
          'pad_1': const TesseractLineResult(
            id: 'pad_1',
            text: 'kitap okuma usulü',
            confidence: 92,
            succeeded: true,
          ),
          'skip_0': const TesseractLineResult(
            id: 'skip_0',
            text: 'hakikat bilgisi',
            confidence: 89,
            succeeded: true,
          ),
        },
      );

      final coordinator = PaddleHybridOcrCoordinator(
        lineVerifier: fakeVerifier,
        modelManager: tessMgr,
      );

      final refined = await coordinator.refineWithTesseract(
        output: paddleOut,
        imagePath: '',
        restoration: restoration,
        profile: OcrPrecisionProfile.highPrecision,
      );

      expect(refined.verifiedLinesCount, equals(1));
      expect(refined.recoveredSkippedInkCount, equals(1));
      expect(refined.appliedDeskew, isTrue);
      expect(refined.refinedOutput.lines.length, equals(3));
      expect(refined.refinedOutput.lines[0].text, equals('Kitap ve sünnet yolu'));
      expect(refined.refinedOutput.lines[1].text, equals('kitap okuma usulü'));
      expect(refined.refinedOutput.lines[2].text, equals('hakikat bilgisi'));
    });

    test('PaddleHybridOcrCoordinator degrades gracefully when Tesseract runtime is unavailable',
        () async {
      final tessMgr = await buildReadyTesseractManager();
      addTearDown(tessMgr.dispose);

      const paddleOut = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.80,
        layoutBoxes: [],
        lines: [
          PaddleRecognizedLine(
            text: 'k1tap usulü',
            confidence: 0.55,
            bounds: Rect.fromLTRB(100, 140, 400, 180),
          ),
        ],
      );

      final coordinator = PaddleHybridOcrCoordinator(
        lineVerifier: _FakeTesseractVerifier(isAvailable: false),
        modelManager: tessMgr,
      );

      final refined = await coordinator.refineWithTesseract(
        output: paddleOut,
        imagePath: '',
        restoration: DocumentRestorationResult.empty,
        profile: OcrPrecisionProfile.balanced,
      );

      expect(refined.verifiedLinesCount, equals(0));
      expect(refined.refinedOutput.lines.first.text, equals('k1tap usulü'));
    });

    test('ScannedPdfOcrService passes highPrecision profile and stamps paddle_onnx_v5_hq',
        () async {
      final payloads = <String, List<int>>{
        'layout': utf8.encode('layout'),
        'det': utf8.encode('det'),
        'latin_rec': utf8.encode('latin-rec'),
        'latin_dict': utf8.encode("character_dict:\n  - a\n"),
        'arabic_rec': utf8.encode('arabic-rec'),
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

      final paddleMgr = PaddleOcrModelManager(
        specs: specs,
        rootDirectoryProvider: () async => tempDir,
        downloader: (url, partFile, onChunk) async {
          final key = url.pathSegments.last.replaceAll('.bin', '');
          await partFile.writeAsBytes(payloads[key]!, flush: true);
          onChunk(payloads[key]!.length);
        },
      );
      addTearDown(paddleMgr.dispose);
      await paddleMgr.ensureModelsDownloaded();

      const fakeOutput = PaddlePageOcrOutput(
        imageWidth: 1000,
        imageHeight: 1400,
        averageConfidence: 0.95,
        layoutBoxes: [
          PaddleLayoutBox(
            classId: 2,
            category: PaddleLayoutCategory.text,
            score: 0.94,
            bounds: Rect.fromLTRB(80, 120, 920, 400),
          ),
        ],
        lines: [
          PaddleRecognizedLine(
            text: 'Doğru ve temiz sayfa akışı.',
            confidence: 0.95,
            bounds: Rect.fromLTRB(100, 150, 750, 195),
          ),
        ],
      );

      final gateway = _RecordingPaddleGateway(fakeOutput);
      final service = ScannedPdfOcrService(
        paddleModelManager: paddleMgr,
        paddleOcrGateway: gateway,
        lineVerifierGateway: _FakeTesseractVerifier(isAvailable: false),
      );

      final result = await service.tryProcessWithPaddleOnnx(
        filePath: '${tempDir.path}/dummy.pdf',
        pageIndex: 0,
        imagePath: '',
        restoration: DocumentRestorationResult.empty,
        precisionProfile: OcrPrecisionProfile.highPrecision,
      );

      expect(result, isNotNull);
      expect(gateway.lastProfile?.mode, equals(OcrPrecisionMode.highPrecision));
      expect(result!.ocrEngine, equals('paddle_onnx_v5_hq'));
      expect(result.rawText, contains('Doğru ve temiz sayfa akışı.'));
    });
  });
}
