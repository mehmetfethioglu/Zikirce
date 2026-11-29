import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Rect;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    hide TextBlock;

import '../domain/content_block.dart';
import '../domain/reading_mode_hysteresis.dart';
import '../engine/encoding_normalizer.dart';
import '../engine/glyph_reverse_mapper.dart';
import '../engine/layout_column_detector.dart';
import '../engine/ocr_proofreader_engine.dart';
import '../engine/smart_reflow_pipeline.dart';
import '../engine/text_segmenter.dart';
import 'apple_vision_ocr_service.dart';
import 'native_document_restorer.dart';
import 'optical_mask_cache_service.dart';
import 'pdf_page_rasterizer.dart';
import 'scanned_ocr_cache_repository.dart';
import 'tesseract_line_verifier.dart';
import 'tesseract_model_manager.dart';

class _LegacyRecognizedOutput {
  final List<PositionedTextLine> lines = [];
  final Map<String, double> lowConfidenceWords = {};
  final List<OcrWordBox> wordBoxes = [];
  double meanConfidence = 0.90;
  bool handledByAppleVision = false;
}

/// Fallback OCR runner for iOS Apple Vision and Android ML Kit + Tesseract 5 LSTM
/// line arbitration when Paddle ONNX models are not active.
class MlKitLegacyOcrRunner {
  final AppleVisionOcrService appleVision;
  final TesseractModelManager modelManager;
  final OcrLineVerifierGateway lineVerifier;
  final ScannedOcrCacheRepository cacheRepo;

  const MlKitLegacyOcrRunner({
    required this.appleVision,
    required this.modelManager,
    required this.lineVerifier,
    required this.cacheRepo,
  });

  Future<ScannedPageOcrResult> processLegacyImage({
    required String filePath, required int pageIndex, required RenderedPdfPage rendered,
    required DocumentRestorationResult restoration, required OpticalMaskEntry? maskEntry,
    required String? tempImagePath, required bool isMobile,
  }) async {
    final recOut = _LegacyRecognizedOutput();
    if (isMobile && tempImagePath != null) {
      if (!AppleVisionOcrService.isSupported ||
          !await _tryAppleVision(tempImagePath, rendered, recOut)) {
        if (!kIsWeb && Platform.isAndroid) unawaited(modelManager.ensureModelsDownloadedInBackground());
        await _runMlKitRecognition(tempImagePath, rendered, restoration, recOut);
      }
    }
    if (recOut.lines.isEmpty && (restoration.lines.isEmpty || maskEntry == null)) {
      return const ScannedPageOcrResult.empty();
    }
    return _assembleAndCacheLegacyResult(filePath, pageIndex, rendered, restoration, maskEntry, recOut);
  }

  Future<bool> _tryAppleVision(
    String tempImagePath, RenderedPdfPage rendered, _LegacyRecognizedOutput out,
  ) async {
    final avRes = await appleVision.recognizeImage(imagePath: tempImagePath);
    if (!avRes.isNotEmpty) return false;
    out.handledByAppleVision = true;
    out.meanConfidence = avRes.averageConfidence;
    out.wordBoxes.addAll(avRes.wordBoxes);
    for (final avLine in avRes.lines) {
      final bounds = Rect.fromLTWH(
        avLine.normalizedLeft * rendered.pageWidth, avLine.normalizedTop * rendered.pageHeight,
        avLine.normalizedWidth * rendered.pageWidth, avLine.normalizedHeight * rendered.pageHeight,
      );
      out.lines.add(PositionedTextLine(
        text: avLine.text, bounds: bounds, fontSize: bounds.height > 0 ? bounds.height : 12.0,
      ));
      for (final wb in avLine.words) {
        if (wb.confidence < 0.78) {
          final lower = OcrProofreaderEngine.toTurkishLower(wb.word);
          if (lower.length >= 2) out.lowConfidenceWords[lower] = wb.confidence;
        }
      }
    }
    return true;
  }

  Future<void> _runMlKitRecognition(
    String tempImagePath, RenderedPdfPage rendered,
    DocumentRestorationResult restoration, _LegacyRecognizedOutput out,
  ) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final lineMinConfs = <double>[];
    final linePixelRects = <Rect>[];
    double confSum = 0.0;
    int confCount = 0;

    try {
      final recognized = await recognizer.processImage(InputImage.fromFilePath(tempImagePath));
      final normW = rendered.renderWidth > 0 ? rendered.renderWidth : rendered.pageWidth;
      final normH = rendered.renderHeight > 0 ? rendered.renderHeight : rendered.pageHeight;
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final stats = _collectMlKitLine(line, rendered, normW, normH, out);
          lineMinConfs.add(stats.minConf);
          linePixelRects.add(line.boundingBox);
          confSum += stats.confSum;
          confCount += stats.confCount;
        }
      }
      if (restoration.isValid) {
        await applyHybridLineVerification(
          restoration: restoration, lines: out.lines, mlKitLineMinConfidences: lineMinConfs,
          mlKitLinePixelRects: linePixelRects, pageLowConfidenceWords: out.lowConfidenceWords,
          pageWidth: rendered.pageWidth, pageHeight: rendered.pageHeight,
          scaleX: rendered.scaleX, scaleY: rendered.scaleY,
        );
      }
      if (confCount > 0) out.meanConfidence = (confSum / confCount).clamp(0.0, 1.0);
    } finally {
      await recognizer.close();
    }
  }

  ({double minConf, double confSum, int confCount}) _collectMlKitLine(
    TextLine line, RenderedPdfPage rendered, double normW, double normH, _LegacyRecognizedOutput out,
  ) {
    final box = line.boundingBox;
    final unscaled = Rect.fromLTWH(
      box.left / rendered.scaleX, box.top / rendered.scaleY,
      box.width / rendered.scaleX, box.height / rendered.scaleY,
    );
    final lineAnalysis = analyzeMlKitLineGeometryAndConfidence(line);
    double lineMinConf = 1.0;
    lineAnalysis.$2.forEach((wordKey, conf) {
      if (conf < lineMinConf) lineMinConf = conf;
      final prev = out.lowConfidenceWords[wordKey];
      if (prev == null || conf < prev) out.lowConfidenceWords[wordKey] = conf;
    });

    double confSum = 0.0;
    int confCount = 0;
    for (final el in line.elements) {
      final elConf = (el.confidence ?? 0.90).clamp(0.0, 1.0);
      if (elConf < lineMinConf) lineMinConf = elConf;
      confSum += elConf;
      confCount++;
      out.wordBoxes.add(OcrWordBox(
        word: el.text.trim(),
        normalizedLeft: (el.boundingBox.left / normW).clamp(0.0, 1.0),
        normalizedTop: (el.boundingBox.top / normH).clamp(0.0, 1.0),
        normalizedWidth: (el.boundingBox.width / normW).clamp(0.0, 1.0),
        normalizedHeight: (el.boundingBox.height / normH).clamp(0.0, 1.0),
        confidence: elConf,
      ));
    }
    out.lines.add(PositionedTextLine(
      text: lineAnalysis.$1, bounds: unscaled, fontSize: unscaled.height > 0 ? unscaled.height : 12.0,
    ));
    return (minConf: lineMinConf, confSum: confSum, confCount: confCount);
  }

  Future<ScannedPageOcrResult> _assembleAndCacheLegacyResult(
    String filePath, int pageIndex, RenderedPdfPage rendered,
    DocumentRestorationResult restoration, OpticalMaskEntry? maskEntry, _LegacyRecognizedOutput recOut,
  ) async {
    final orderedLines = LayoutColumnDetector.orderLinesByReadingFlow(
      rawLines: recOut.lines, pageWidth: rendered.pageWidth, pageHeight: rendered.pageHeight,
    );
    final rawExtractedText = orderedLines.isNotEmpty
        ? SmartReflowPipeline.joinOrderedLinesWithParagraphBreaks(orderedLines, rendered.pageWidth)
        : recOut.lines.map((l) => l.text).join('\n');

    final mapped = EncodingNormalizer.normalizeEncodings(GlyphReverseMapper.reverseMap(rawExtractedText));
    final cleanText = TextSegmenter.cleanOcrAndLigatures(
      EncodingNormalizer.cleanPunctuationSpacing(
        EncodingNormalizer.stripHeaderAndFooter(EncodingNormalizer.deHyphenate(mapped)),
      ),
    );
    final pageResult = TextSegmenter.extractFootnotesAndBody(cleanText);
    final paragraphs = TextSegmenter.segmentIntoParagraphs(
      pageResult.bodyText, pageFootnotes: pageResult.footnotes, hadCorruptedCalligraphy: pageResult.hadCorruptedCalligraphy,
    );
    final blocks = <ContentBlock>[
      for (final p in paragraphs)
        if (!p.isCalligraphyFallback)
          TextBlock(text: p.rawText, isHeading: p.isHeading, isArabic: p.isArabic, footnoteAnchors: p.footnoteAnchors),
      if (maskEntry != null && restoration.lines.isNotEmpty)
        ...extractMissedInkBlocks(
          restoration: restoration, maskPath: maskEntry.maskImagePath,
          ocrLines: recOut.lines, pageWidth: rendered.pageWidth, pageHeight: rendered.pageHeight,
        ),
    ];

    final hasNonLatin = blocks.any((b) => b is TextBlock && b.isArabic) ||
        blocks.any((b) => b is OpticalInkBlock) || pageResult.hadCorruptedCalligraphy;
    final proofread = OcrProofreaderEngine.proofreadBlocks(
      blocks, unhealedRawText: rawExtractedText, mlKitLowConfidenceWords: recOut.lowConfidenceWords,
    );
    final finalBlocks = proofread.blocks;
    final finalBodyText = finalBlocks.whereType<TextBlock>().map((b) => b.text).join('\n\n');
    final unknownRatio = proofread.report.suggestionCount / math.max(1, proofread.report.totalWordsScanned);
    final pageConfidence = (recOut.meanConfidence - unknownRatio * 0.55).clamp(0.0, 1.0);
    final recommendedMode = pageConfidence < ReadingModeHysteresis.singlePageFallbackThreshold
        ? ReaderDisplayMode.opticalReflow
        : ReaderDisplayMode.textReflow;
    final usedEngine = recOut.handledByAppleVision ? 'apple_vision' : 'mlkit';

    await cacheRepo.saveScannedPage(
      filePath: filePath, pageIndex: pageIndex, rawText: rawExtractedText, blocks: finalBlocks,
      hasNonLatin: hasNonLatin, wordBoxes: recOut.wordBoxes, ocrConfidence: pageConfidence,
      recommendedMode: recommendedMode.name, ocrEngine: usedEngine,
    );
    return ScannedPageOcrResult(
      blocks: finalBlocks, rawText: finalBodyText.isNotEmpty ? finalBodyText : pageResult.bodyText,
      hasNonLatinOrVisualWarning: hasNonLatin, isFromCache: false, ocrReviewReport: proofread.report,
      ocrConfidence: pageConfidence, wordBoxes: recOut.wordBoxes, opticalAlphaMaskPath: maskEntry?.maskImagePath,
      opticalWordBlobs: maskEntry?.wordBlobs ?? const [], opticalImageWidth: maskEntry?.imageWidth ?? restoration.width,
      opticalImageHeight: maskEntry?.imageHeight ?? restoration.height, detectedSkewDeg: restoration.detectedSkewDeg,
      ocrEngine: usedEngine,
    );
  }

  /// ML Kit şüpheli satırlarını ve atlanan mürekkep satırlarını Tesseract 5 LSTM ile doğrular.
  Future<({int upgradedMlLines, int promotedSkippedLines})> applyHybridLineVerification({
    required DocumentRestorationResult restoration, required List<PositionedTextLine> lines,
    required List<double> mlKitLineMinConfidences, required List<Rect> mlKitLinePixelRects,
    required Map<String, double> pageLowConfidenceWords, required double pageWidth,
    required double pageHeight, required double scaleX, required double scaleY,
  }) async {
    if (!restoration.isValid || restoration.restoredPngBytes.isEmpty) {
      return (upgradedMlLines: 0, promotedSkippedLines: 0);
    }
    try {
      final tessdataDir = await modelManager.getTessdataDirectoryIfReady();
      if (tessdataDir == null || !lineVerifier.isAvailable) return (upgradedMlLines: 0, promotedSkippedLines: 0);

      final mlPairs = [
        for (int i = 0; i < lines.length; i++)
          (text: lines[i].text, minWordConfidence: i < mlKitLineMinConfidences.length ? mlKitLineMinConfidences[i] : 1.0),
      ];
      final suspicious = OcrEnsembleArbitrator.selectSuspiciousMlKitLineIndices(mlPairs);
      final skipped = OcrEnsembleArbitrator.selectSkippedInkLines(
        restoration: restoration, ocrLines: lines, pageWidth: pageWidth, pageHeight: pageHeight,
      );
      final tasks = _buildHybridTasks(restoration, suspicious, mlKitLinePixelRects, skipped);
      if (tasks.isEmpty) return (upgradedMlLines: 0, promotedSkippedLines: 0);

      final batch = await lineVerifier.verifyPageLines(
        TesseractLineVerificationRequest(tessdataDir: tessdataDir, restoredPngBytes: restoration.restoredPngBytes, tasks: tasks),
      );
      if (batch.results.isEmpty) return (upgradedMlLines: 0, promotedSkippedLines: 0);

      return _applyHybridDecisions(
        batch, suspicious, skipped, lines, mlKitLineMinConfidences, pageLowConfidenceWords, scaleX, scaleY,
      );
    } catch (e) {
      debugPrint('MlKitLegacyOcrRunner hybrid verification fallback: $e');
      return (upgradedMlLines: 0, promotedSkippedLines: 0);
    }
  }

  List<TesseractLineTask> _buildHybridTasks(
    DocumentRestorationResult restoration, List<int> suspicious,
    List<Rect> pixelRects, List<RestoredInkLine> skipped,
  ) {
    final tasks = <TesseractLineTask>[];
    for (final idx in suspicious) {
      if (idx >= pixelRects.length) continue;
      final r = pixelRects[idx];
      final x = r.left.floor().clamp(0, restoration.width - 1);
      final y = r.top.floor().clamp(0, restoration.height - 1);
      tasks.add(TesseractLineTask(
        id: 'ml_$idx', cropX: x, cropY: y,
        cropWidth: r.width.ceil().clamp(1, restoration.width - x),
        cropHeight: r.height.ceil().clamp(1, restoration.height - y), languages: 'tur',
      ));
    }
    for (int i = 0; i < skipped.length; i++) {
      final ink = skipped[i];
      tasks.add(TesseractLineTask(
        id: 'skip_$i', cropX: ink.x, cropY: ink.y, cropWidth: ink.width, cropHeight: ink.height, languages: 'ara+tur',
      ));
    }
    return tasks;
  }

  ({int upgradedMlLines, int promotedSkippedLines}) _applyHybridDecisions(
    TesseractLineVerificationBatchResult batch, List<int> suspicious, List<RestoredInkLine> skipped,
    List<PositionedTextLine> lines, List<double> mlConfs, Map<String, double> lowWords,
    double scaleX, double scaleY,
  ) {
    int upgraded = 0;
    for (final idx in suspicious) {
      final res = batch.results['ml_$idx'];
      if (res == null || !res.succeeded) continue;
      final old = lines[idx];
      final decision = OcrEnsembleArbitrator.arbitrateTurkishLine(
        mlKitText: old.text, mlKitConfidence: idx < mlConfs.length ? mlConfs[idx] : 0.7,
        tesseractText: res.text, tesseractConfidence: res.confidence,
      );
      if (!decision.acceptedTesseract || decision.text.isEmpty) continue;
      lines[idx] = PositionedTextLine(text: decision.text, bounds: old.bounds, fontSize: old.fontSize);
      upgraded++;
      for (final tok in old.text.split(RegExp(r'\s+'))) {
        final key = OcrProofreaderEngine.toTurkishLower(
          tok.replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), ''),
        );
        if (key.length >= 2) lowWords.remove(key);
      }
    }

    int promoted = 0;
    final sx = scaleX > 0 ? scaleX : 1.0, sy = scaleY > 0 ? scaleY : 1.0;
    for (int i = 0; i < skipped.length; i++) {
      final res = batch.results['skip_$i'];
      if (res == null || !res.succeeded) continue;
      final eval = OcrEnsembleArbitrator.evaluateSkippedInkLine(
        tesseractText: res.text, tesseractConfidence: res.confidence,
      );
      if (!eval.promote || eval.cleanedText.isEmpty) continue;
      final ink = skipped[i];
      final bounds = Rect.fromLTWH(ink.x / sx, ink.y / sy, ink.width / sx, ink.height / sy);
      lines.add(PositionedTextLine(
        text: eval.cleanedText, bounds: bounds, fontSize: bounds.height > 0 ? bounds.height : 12.0,
      ));
      promoted++;
    }
    return (upgradedMlLines: upgraded, promotedSkippedLines: promoted);
  }

  List<OpticalInkBlock> extractMissedInkBlocks({
    required DocumentRestorationResult restoration, required String maskPath,
    required List<PositionedTextLine> ocrLines, required double pageWidth, required double pageHeight,
  }) {
    if (restoration.width <= 0 || restoration.height <= 0 || pageWidth <= 0 || pageHeight <= 0) return const [];
    final blocks = <OpticalInkBlock>[];
    for (final ink in restoration.lines) {
      if (ink.width < restoration.width * 0.08 || ink.height < 10) continue;
      if (!OcrEnsembleArbitrator.isInkLineCoveredByOcr(
        inkLine: ink, imageWidth: restoration.width, imageHeight: restoration.height,
        ocrLines: ocrLines, pageWidth: pageWidth, pageHeight: pageHeight,
      )) {
        blocks.add(OpticalInkBlock(
          title: 'Orijinal Baskı / Arapça Satır Kesiti', alphaMaskPath: maskPath,
          cropRect: Rect.fromLTWH(ink.x.toDouble(), ink.y.toDouble(), ink.width.toDouble(), ink.height.toDouble()),
          isArabic: true,
        ));
        if (blocks.length >= 6) break;
      }
    }
    return blocks;
  }

  /// Katman 1: ML Kit `TextElement` & `TextSymbol` Güven Çıkarımı ve Mikro-Boşluk Füzyonu.
  static (String, Map<String, double>) analyzeMlKitLineGeometryAndConfidence(TextLine line) {
    final elements = line.elements;
    if (elements.isEmpty) return (line.text, const {});
    final lowConfidenceWords = <String, double>{};
    double totalCharWidth = 0.0;
    int totalChars = 0;

    for (final el in elements) {
      final len = el.text.trim().length;
      if (len > 0 && el.boundingBox.width > 0) {
        totalCharWidth += el.boundingBox.width;
        totalChars += len;
      }
      double minConf = el.confidence ?? 1.0;
      for (final sym in el.symbols) {
        final sConf = sym.confidence;
        if (sConf != null && sConf < minConf) minConf = sConf;
      }
      if (minConf < 0.78) {
        final cleanLower = el.text.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase()
            .replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '');
        if (cleanLower.length >= 2 && cleanLower.length <= 48) {
          final prev = lowConfidenceWords[cleanLower];
          if (prev == null || minConf < prev) lowConfidenceWords[cleanLower] = minConf;
        }
      }
    }

    final microGapThreshold = (totalChars > 0 ? (totalCharWidth / totalChars) : 12.0) * 0.48;
    final sb = StringBuffer(elements.first.text);
    for (int i = 1; i < elements.length; i++) {
      final prev = elements[i - 1], curr = elements[i];
      final gap = curr.boundingBox.left - prev.boundingBox.right;
      if (gap >= -2.0 && gap < microGapThreshold &&
          OcrProofreaderEngine.shouldFuseMicroGapElements(prev.text, curr.text)) {
        sb.write(curr.text);
      } else {
        sb..write(' ')..write(curr.text);
      }
    }
    return (sb.toString(), lowConfidenceWords);
  }
}
