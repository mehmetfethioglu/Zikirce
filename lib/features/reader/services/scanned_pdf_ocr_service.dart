import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Rect;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    hide TextBlock;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../data/datasources/database_helper.dart';
import '../domain/content_block.dart';
import '../domain/ocr_precision_profile.dart';
import '../domain/paddle_ocr_models.dart';
import '../domain/reading_mode_hysteresis.dart';
import '../engine/layout_column_detector.dart';
import '../engine/ocr_proofreader_engine.dart';
import '../engine/paddle_layout_reflow_assembler.dart';
import 'apple_vision_ocr_service.dart';
import 'mlkit_legacy_ocr_runner.dart';
import 'native_document_restorer.dart';
import 'optical_mask_cache_service.dart';
import 'paddle_hybrid_ocr_coordinator.dart';
import 'paddle_ocr_model_manager.dart';
import 'paddle_onnx_ocr_service.dart';
import 'pdf_page_rasterizer.dart';
import 'scanned_ocr_cache_repository.dart';
import 'tesseract_line_verifier.dart';
import 'tesseract_model_manager.dart';

export 'scanned_ocr_cache_repository.dart' show ScannedPageOcrResult;

/// Taranmış PDF sayfalarını C++/FFI restorasyonu + `PP-DocLayout + PP-OCRv5` +
/// Tesseract 5 LSTM hibrit doğrulaması ve Apple Vision / ML Kit ile çözen orkestratör.
class ScannedPdfOcrService {
  final DatabaseHelper? dbHelper;
  final OpticalMaskCacheService opticalCache;
  final AppleVisionOcrService appleVision;
  final TesseractModelManager? tesseractModelManager;
  final OcrLineVerifierGateway? lineVerifierGateway;
  final PaddleOcrModelManager? paddleModelManager;
  final PaddleOnnxOcrGateway? paddleOcrGateway;

  const ScannedPdfOcrService({
    this.dbHelper,
    this.opticalCache = const OpticalMaskCacheService(),
    this.appleVision = const AppleVisionOcrService(),
    this.tesseractModelManager,
    this.lineVerifierGateway,
    this.paddleModelManager,
    this.paddleOcrGateway,
  });

  TesseractModelManager get _modelManager =>
      tesseractModelManager ?? TesseractModelManager.instance;
  OcrLineVerifierGateway get _lineVerifier =>
      lineVerifierGateway ?? TesseractLineVerifier.instance;
  PaddleOcrModelManager get _paddleModels =>
      paddleModelManager ?? PaddleOcrModelManager.instance;
  PaddleOnnxOcrGateway get _paddleGateway =>
      paddleOcrGateway ?? PaddleOnnxOcrService.instance;
  ScannedOcrCacheRepository get _cacheRepo =>
      ScannedOcrCacheRepository(dbHelper: dbHelper, opticalCache: opticalCache);
  MlKitLegacyOcrRunner get _legacyRunner => MlKitLegacyOcrRunner(
        appleVision: appleVision,
        modelManager: _modelManager,
        lineVerifier: _lineVerifier,
        cacheRepo: _cacheRepo,
      );

  /// SQLite önbelleğinde bu sayfa için kaydedilmiş OCR sonucu varsa döndürür.
  Future<ScannedPageOcrResult?> tryGetCachedOrCorrectedPage({
    required String filePath,
    required int pageIndex,
  }) async {
    final paddleReady =
        !kIsWeb && Platform.isAndroid && await _paddleModels.areAllModelsReady();
    return _cacheRepo.tryGetCachedOrCorrectedPage(
      filePath: filePath, pageIndex: pageIndex, isPaddleReady: paddleReady,
    );
  }

  /// Herhangi bir PDF sayfası için yalnızca şeffaf K2pdfopt optik baskı maskesini üretir.
  Future<OpticalMaskEntry?> generateOpticalMaskOnly({
    required String filePath,
    required int pageIndex,
  }) async {
    if (filePath.isEmpty || filePath.startsWith('sample://')) return null;
    final existing = await opticalCache.getMask(filePath: filePath, pageIndex: pageIndex);
    if (existing != null) return existing;

    final rendered = await const PdfPageRasterizer()
        .renderPage(filePath: filePath, pageIndex: pageIndex);
    if (rendered == null) return null;
    final restoration =
        await NativeDocumentRestorer.restoreAndSegmentPage(pagePngBytes: rendered.pngBytes);
    if (!restoration.isValid) return null;
    return opticalCache.putMask(
      filePath: filePath, pageIndex: pageIndex, restoration: restoration,
    );
  }

  /// Belirtilen taranmış PDF sayfasını C++ restorasyonu + yerel OCR ile çözümler.
  Future<ScannedPageOcrResult> processScannedPage({
    required String filePath,
    required int pageIndex,
    double originalPageWidth = 0,
    double originalPageHeight = 0,
    bool bypassCache = false,
    OcrPrecisionProfile? precisionProfile,
  }) async {
    final profile =
        precisionProfile ?? OcrPrecisionProfile.forMode(OcrPrecisionMode.balanced);
    if (filePath.isEmpty || filePath.startsWith('sample://') || !await File(filePath).exists()) {
      return const ScannedPageOcrResult.empty();
    }
    if (!bypassCache) {
      final cached = await tryGetCachedOrCorrectedPage(filePath: filePath, pageIndex: pageIndex);
      if (cached != null) return cached;
    }

    String? tempImagePath;
    try {
      final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
      if (!kIsWeb && Platform.isAndroid && await _paddleModels.areAllModelsReady()) {
        final fastRes = await _runPaddleFastPath(
          filePath, pageIndex, originalPageWidth, originalPageHeight, profile,
        );
        if (fastRes != null) return fastRes;
      }

      final rendered = await const PdfPageRasterizer().renderPage(
        filePath: filePath, pageIndex: pageIndex,
        originalPageWidth: originalPageWidth, originalPageHeight: originalPageHeight,
      );
      if (rendered == null) return const ScannedPageOcrResult.empty();

      final restoration =
          await NativeDocumentRestorer.restoreAndSegmentPage(pagePngBytes: rendered.pngBytes);
      final ocrInput = restoration.isValid ? restoration.restoredPngBytes : rendered.pngBytes;
      final maskEntry = restoration.isValid
          ? await opticalCache.putMask(filePath: filePath, pageIndex: pageIndex, restoration: restoration)
          : null;

      if (isMobile) {
        final tempDir = await getTemporaryDirectory();
        tempImagePath = p.join(tempDir.path, 'ocr_${filePath.hashCode}_p$pageIndex.png');
        await File(tempImagePath).writeAsBytes(ocrInput, flush: true);
        if (!kIsWeb && Platform.isAndroid) {
          unawaited(_paddleModels.ensureModelsDownloadedInBackground());
        }
        final paddleFallback = await _tryPaddleBeforeLegacy(
          filePath, pageIndex, tempDir.path, tempImagePath, rendered, restoration,
          maskEntry?.maskImagePath, profile,
        );
        if (paddleFallback != null) return paddleFallback;
      }

      return await _legacyRunner.processLegacyImage(
        filePath: filePath, pageIndex: pageIndex, rendered: rendered, restoration: restoration,
        maskEntry: maskEntry, tempImagePath: tempImagePath, isMobile: isMobile,
      );
    } catch (e) {
      debugPrint('ScannedPdfOcrService exception: $e');
      return const ScannedPageOcrResult.empty();
    } finally {
      await _deleteIfExists(tempImagePath);
    }
  }

  Future<ScannedPageOcrResult?> _runPaddleFastPath(
    String filePath, int pageIndex, double origW, double origH, OcrPrecisionProfile profile,
  ) async {
    final fastRendered = await const PdfPageRasterizer().renderPage(
      filePath: filePath, pageIndex: pageIndex, originalPageWidth: origW,
      originalPageHeight: origH, fastPaddleRender: !profile.useLosslessPng, precisionProfile: profile,
    );
    if (fastRendered == null) return const ScannedPageOcrResult.empty();

    final prepared = await PaddleHybridOcrCoordinator(
      lineVerifier: _lineVerifier, modelManager: _modelManager,
    ).preparePageImage(
      renderedBytes: fastRendered.pngBytes, width: fastRendered.renderWidth.round(),
      height: fastRendered.renderHeight.round(), profile: profile,
    );
    final tempDir = await getTemporaryDirectory();
    final ext = (profile.useLosslessPng || prepared.appliedDeskew || profile.enableFullRestoration) ? 'png' : 'jpg';
    final fastPath = p.join(tempDir.path, 'ocr_fast_${filePath.hashCode}_p$pageIndex.$ext');
    try {
      await File(fastPath).writeAsBytes(prepared.imageBytes, flush: true);
      return await tryProcessWithPaddleOnnx(
        filePath: filePath, pageIndex: pageIndex, imagePath: fastPath, restoration: prepared.restoration,
        maskPath: null, precisionProfile: profile, sourceImageBytes: fastRendered.pngBytes,
      );
    } finally {
      await _deleteIfExists(fastPath);
    }
  }

  Future<ScannedPageOcrResult?> _tryPaddleBeforeLegacy(
    String filePath, int pageIndex, String tempDirPath, String restoredPath,
    RenderedPdfPage rendered, DocumentRestorationResult restoration, String? maskPath, OcrPrecisionProfile profile,
  ) async {
    final useClean = !restoration.isValid || restoration.detectedSkewDeg.abs() < 0.8;
    String? cleanPath;
    try {
      String inputPath = restoredPath;
      if (useClean && rendered.pngBytes.isNotEmpty) {
        cleanPath = p.join(tempDirPath, 'ocr_paddle_${filePath.hashCode}_p$pageIndex.png');
        await File(cleanPath).writeAsBytes(rendered.pngBytes, flush: true);
        inputPath = cleanPath;
      }
      return await tryProcessWithPaddleOnnx(
        filePath: filePath, pageIndex: pageIndex, imagePath: inputPath,
        restoration: restoration, maskPath: maskPath, precisionProfile: profile,
      );
    } finally {
      await _deleteIfExists(cleanPath);
    }
  }

  /// `PP-DocLayout-S` + `PP-OCRv5` ONNX Runtime üzerinden sayfayı işler ve Tesseract 5 ile doğrular.
  @visibleForTesting
  Future<ScannedPageOcrResult?> tryProcessWithPaddleOnnx({
    required String filePath,
    required int pageIndex,
    required String imagePath,
    required DocumentRestorationResult restoration,
    String? maskPath,
    OcrPrecisionProfile? precisionProfile,
    Uint8List? sourceImageBytes,
  }) async {
    final profile = precisionProfile ?? OcrPrecisionProfile.forMode(OcrPrecisionMode.balanced);
    try {
      final modelPaths = await _paddleModels.getModelPathsIfReady();
      if (modelPaths == null || !await _paddleGateway.isRuntimeAvailable()) return null;

      final rawOutput = await _paddleGateway.recognizePage(
        modelPaths: modelPaths, imagePath: imagePath,
        layoutScoreThreshold: profile.layoutScoreThreshold, precisionProfile: profile,
      );
      if (!rawOutput.isNotEmpty || rawOutput.lines.isEmpty) return null;

      await OcrProofreaderEngine.ensureInitialized();
      final refined = await PaddleHybridOcrCoordinator(
        lineVerifier: _lineVerifier, modelManager: _modelManager,
      ).refineWithTesseract(
        output: rawOutput, imagePath: imagePath, restoration: restoration,
        profile: profile, sourceImageBytes: sourceImageBytes,
      );
      return await _finalizePaddleOutput(
        filePath, pageIndex, refined.refinedOutput, restoration, maskPath, profile,
      );
    } catch (e) {
      debugPrint('ScannedPdfOcrService.tryProcessWithPaddleOnnx warning: $e');
      return null;
    }
  }

  Future<ScannedPageOcrResult?> _finalizePaddleOutput(
    String filePath, int pageIndex, PaddlePageOcrOutput output,
    DocumentRestorationResult restoration, String? maskPath, OcrPrecisionProfile profile,
  ) async {
    String? effMask = maskPath;
    List<OpticalWordBlob> effBlobs = restoration.wordBlobs;
    int effW = restoration.width, effH = restoration.height;
    double effSkew = restoration.detectedSkewDeg;

    if (output.layoutBoxes.any((b) => b.category.isVisualRegion) &&
        (effMask == null || effMask.isEmpty) && !filePath.startsWith('sample://')) {
      final lazy = await generateOpticalMaskOnly(filePath: filePath, pageIndex: pageIndex);
      if (lazy != null) {
        effMask = lazy.maskImagePath;
        effBlobs = lazy.wordBlobs;
        effW = lazy.imageWidth;
        effH = lazy.imageHeight;
        effSkew = lazy.detectedSkewDeg;
      }
    }

    final assembled = PaddleLayoutReflowAssembler.assembleBlocks(
      output: output, opticalAlphaMaskPath: effMask, visualMinScore: profile.layoutSkipScoreThreshold,
    );
    if (assembled.blocks.isEmpty) return null;

    final proofread = OcrProofreaderEngine.proofreadBlocks(
      assembled.blocks, unhealedRawText: assembled.rawText,
    );
    final finalBlocks = proofread.blocks;
    final finalBodyText = finalBlocks.whereType<TextBlock>().map((b) => b.text).join('\n\n');
    final unknownRatio = proofread.report.suggestionCount / math.max(1, proofread.report.totalWordsScanned);
    final pageConfidence = (output.averageConfidence - unknownRatio * 0.45).clamp(0.0, 1.0);
    final recMode = pageConfidence < ReadingModeHysteresis.singlePageFallbackThreshold
        ? ReaderDisplayMode.opticalReflow
        : ReaderDisplayMode.textReflow;

    final normW = output.imageWidth > 0 ? output.imageWidth.toDouble() : 1.0;
    final normH = output.imageHeight > 0 ? output.imageHeight.toDouble() : 1.0;
    final wordBoxes = [
      for (final l in output.lines)
        OcrWordBox(
          word: l.text.trim(),
          normalizedLeft: (l.bounds.left / normW).clamp(0.0, 1.0),
          normalizedTop: (l.bounds.top / normH).clamp(0.0, 1.0),
          normalizedWidth: (l.bounds.width / normW).clamp(0.0, 1.0),
          normalizedHeight: (l.bounds.height / normH).clamp(0.0, 1.0),
          confidence: l.confidence,
        ),
    ];

    await _cacheRepo.saveScannedPage(
      filePath: filePath, pageIndex: pageIndex, rawText: assembled.rawText, blocks: finalBlocks,
      hasNonLatin: assembled.hasVisualOrArabic, wordBoxes: wordBoxes, ocrConfidence: pageConfidence,
      recommendedMode: recMode.name, ocrEngine: profile.engineTag,
    );

    return ScannedPageOcrResult(
      blocks: finalBlocks,
      rawText: finalBodyText.isNotEmpty ? finalBodyText : assembled.rawText,
      hasNonLatinOrVisualWarning: assembled.hasVisualOrArabic,
      isFromCache: false,
      ocrReviewReport: proofread.report,
      ocrConfidence: pageConfidence,
      wordBoxes: wordBoxes,
      opticalAlphaMaskPath: effMask,
      opticalWordBlobs: effBlobs,
      opticalImageWidth: effW,
      opticalImageHeight: effH,
      detectedSkewDeg: effSkew,
      ocrEngine: profile.engineTag,
    );
  }

  @visibleForTesting
  Future<({int upgradedMlLines, int promotedSkippedLines})> applyHybridLineVerification({
    required DocumentRestorationResult restoration,
    required List<PositionedTextLine> lines,
    required List<double> mlKitLineMinConfidences,
    required List<Rect> mlKitLinePixelRects,
    required Map<String, double> pageLowConfidenceWords,
    required double pageWidth,
    required double pageHeight,
    required double scaleX,
    required double scaleY,
  }) =>
      _legacyRunner.applyHybridLineVerification(
        restoration: restoration, lines: lines, mlKitLineMinConfidences: mlKitLineMinConfidences,
        mlKitLinePixelRects: mlKitLinePixelRects, pageLowConfidenceWords: pageLowConfidenceWords,
        pageWidth: pageWidth, pageHeight: pageHeight, scaleX: scaleX, scaleY: scaleY,
      );

  /// Kullanıcının "Gözden Geçir" panelinden yaptığı kelime düzeltmelerini kaydeder.
  Future<void> persistCorrectedPageBlocks({
    required String filePath,
    required int pageIndex,
    required List<ContentBlock> blocks,
    bool hasNonLatin = false,
  }) =>
      _cacheRepo.persistCorrectedPageBlocks(
        filePath: filePath, pageIndex: pageIndex, blocks: blocks, hasNonLatin: hasNonLatin,
      );

  /// Katman 1: ML Kit `TextElement` & `TextSymbol` Güven Çıkarımı ve Mikro-Boşluk Füzyonu.
  static (String, Map<String, double>) analyzeMlKitLineGeometryAndConfidence(TextLine line) =>
      MlKitLegacyOcrRunner.analyzeMlKitLineGeometryAndConfidence(line);

  static Future<void> _deleteIfExists(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (e) {
      debugPrint('ScannedPdfOcrService cleanup warning: $e');
    }
  }
}
