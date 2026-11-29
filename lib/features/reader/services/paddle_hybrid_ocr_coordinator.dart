import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../domain/ocr_precision_profile.dart';
import '../domain/paddle_ocr_models.dart';
import '../engine/layout_column_detector.dart' show PositionedTextLine;
import 'native_document_restorer.dart';
import 'tesseract_line_verifier.dart';
import 'tesseract_model_manager.dart';

/// Summary of Phase 2 adaptive deskew + Tesseract 5 second-opinion arbitration.
@immutable
class PaddleHybridRefinementResult {
  final PaddlePageOcrOutput refinedOutput;
  final int verifiedLinesCount;
  final int recoveredSkippedInkCount;
  final bool appliedDeskew;
  final double detectedSkewDeg;

  const PaddleHybridRefinementResult({
    required this.refinedOutput,
    required this.verifiedLinesCount,
    required this.recoveredSkippedInkCount,
    required this.appliedDeskew,
    required this.detectedSkewDeg,
  });
}

/// Phase 2 hybrid OCR coordinator combining Paddle ONNX layout/lines with:
/// 1. Adaptive deskew & optional full Sauvola restoration before recognition.
/// 2. Selective Tesseract 5 LSTM (`tessdata_best` `tur`/`ara`) second-opinion
///    arbitration for suspicious/low-confidence Paddle lines and skipped ink lines.
class PaddleHybridOcrCoordinator {
  static final RegExp _arabicCharsRegex =
      RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]');

  final OcrLineVerifierGateway lineVerifier;
  final TesseractModelManager modelManager;

  const PaddleHybridOcrCoordinator({
    required this.lineVerifier,
    required this.modelManager,
  });

  /// Prepares page image bytes for Paddle inference according to [profile].
  /// Keeps crisp scans intact unless skew exceeds [OcrPrecisionProfile.deskewMinAngleDeg]
  /// or [OcrPrecisionProfile.enableFullRestoration] is requested.
  Future<({Uint8List imageBytes, DocumentRestorationResult restoration, bool appliedDeskew})>
      preparePageImage({
    required Uint8List renderedBytes,
    required int width,
    required int height,
    required OcrPrecisionProfile profile,
  }) async {
    final emptyRestoration = DocumentRestorationResult(
      width: width,
      height: height,
      detectedSkewDeg: 0.0,
      columnCount: 1,
      restoredPngBytes: Uint8List(0),
      alphaMaskPngBytes: Uint8List(0),
      lines: const [],
      wordBlobs: const [],
      usedNativeFfi: false,
    );

    if (renderedBytes.isEmpty ||
        (!profile.enableDeskew && !profile.enableFullRestoration)) {
      return (imageBytes: renderedBytes, restoration: emptyRestoration, appliedDeskew: false);
    }

    final restoration = await NativeDocumentRestorer.restoreAndSegmentPage(
      pagePngBytes: renderedBytes,
      enableDeskew: profile.enableDeskew,
    );
    if (!restoration.isValid) {
      return (imageBytes: renderedBytes, restoration: emptyRestoration, appliedDeskew: false);
    }

    final significantSkew = restoration.detectedSkewDeg.abs() >= profile.deskewMinAngleDeg;
    final useRestoredImage = profile.enableFullRestoration || significantSkew;

    return (
      imageBytes: useRestoredImage ? restoration.restoredPngBytes : renderedBytes,
      restoration: restoration,
      appliedDeskew: significantSkew,
    );
  }

  /// Runs Tesseract 5 second-opinion verification on low-confidence/suspicious
  /// Paddle lines (and optionally uncovered C++ ink lines in high-precision mode).
  Future<PaddleHybridRefinementResult> refineWithTesseract({
    required PaddlePageOcrOutput output,
    required String imagePath,
    required DocumentRestorationResult restoration,
    required OcrPrecisionProfile profile,
    Uint8List? sourceImageBytes,
  }) async {
    final baseResult = PaddleHybridRefinementResult(
      refinedOutput: output,
      verifiedLinesCount: 0,
      recoveredSkippedInkCount: 0,
      appliedDeskew: restoration.detectedSkewDeg.abs() >= profile.deskewMinAngleDeg,
      detectedSkewDeg: restoration.detectedSkewDeg,
    );

    if (!profile.enableTesseractSecondOpinion ||
        output.lines.isEmpty ||
        !lineVerifier.isAvailable) {
      return baseResult;
    }

    final tessdataDir = await modelManager.getTessdataDirectoryIfReady();
    if (tessdataDir == null || tessdataDir.isEmpty) return baseResult;

    final cropPngBytes = await _resolveCropPngBytes(
      restoration: restoration,
      sourceImageBytes: sourceImageBytes,
      imagePath: imagePath,
    );
    if (cropPngBytes.isEmpty) return baseResult;

    final imgW = output.imageWidth > 0 ? output.imageWidth : math.max(1, restoration.width);
    final imgH = output.imageHeight > 0 ? output.imageHeight : math.max(1, restoration.height);

    final suspiciousIndices = _selectSuspiciousLineIndices(
      lines: output.lines,
      confThreshold: profile.tesseractSuspiciousConfThresh,
      maxLines: profile.mode == OcrPrecisionMode.highPrecision ? 28 : 14,
    );

    final skippedLines = (profile.recoverMissedInk && restoration.isValid)
        ? _selectSkippedInkLinesAgainstPaddle(
            restoration: restoration,
            paddleLines: output.lines,
            pageWidth: imgW.toDouble(),
            pageHeight: imgH.toDouble(),
          )
        : const <RestoredInkLine>[];

    final tasks = _buildVerificationTasks(
      suspiciousIndices: suspiciousIndices,
      lines: output.lines,
      skippedLines: skippedLines,
      imgW: imgW,
      imgH: imgH,
    );
    if (tasks.isEmpty) return baseResult;

    final batch = await lineVerifier.verifyPageLines(
      TesseractLineVerificationRequest(
        tessdataDir: tessdataDir,
        restoredPngBytes: cropPngBytes,
        tasks: tasks,
      ),
    );
    if (batch.results.isEmpty) return baseResult;

    return _applyBatchArbitration(
      output: output,
      suspiciousIndices: suspiciousIndices,
      skippedLines: skippedLines,
      batch: batch,
      restoration: restoration,
      profile: profile,
    );
  }

  Future<Uint8List> _resolveCropPngBytes({
    required DocumentRestorationResult restoration,
    required Uint8List? sourceImageBytes,
    required String imagePath,
  }) async {
    if (restoration.isValid && restoration.restoredPngBytes.isNotEmpty) {
      return restoration.restoredPngBytes;
    }
    var raw = sourceImageBytes ?? Uint8List(0);
    if (raw.isEmpty && imagePath.isNotEmpty) {
      final f = File(imagePath);
      if (await f.exists()) raw = await f.readAsBytes();
    }
    if (raw.isEmpty) return raw;
    // TesseractLineVerifier uses img.decodePng; convert JPEG/other bytes to PNG if needed.
    final isPng = raw.length >= 4 && raw[0] == 0x89 && raw[1] == 0x50;
    if (isPng) return raw;
    final decoded = img.decodeImage(raw);
    if (decoded == null) return Uint8List(0);
    return Uint8List.fromList(img.encodePng(decoded));
  }

  List<int> _selectSuspiciousLineIndices({
    required List<PaddleRecognizedLine> lines,
    required double confThreshold,
    required int maxLines,
  }) {
    final mlPairs = [
      for (final line in lines) (text: line.text, minWordConfidence: line.confidence),
    ];
    final byArbitrator =
        OcrEnsembleArbitrator.selectSuspiciousMlKitLineIndices(mlPairs).toSet();

    final scored = <({int index, double priority})>[];
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.confidence >= confThreshold && !byArbitrator.contains(i)) continue;
      final priority =
          (1.0 - line.confidence) + (byArbitrator.contains(i) ? 0.25 : 0.0);
      scored.add((index: i, priority: priority));
    }
    scored.sort((a, b) => b.priority.compareTo(a.priority));
    return scored.take(maxLines).map((e) => e.index).toList(growable: false);
  }

  List<RestoredInkLine> _selectSkippedInkLinesAgainstPaddle({
    required DocumentRestorationResult restoration,
    required List<PaddleRecognizedLine> paddleLines,
    required double pageWidth,
    required double pageHeight,
  }) {
    final positioned = [
      for (final l in paddleLines)
        PositionedTextLine(
          text: l.text,
          bounds: l.bounds,
          fontSize: math.max(10.0, l.bounds.height),
        ),
    ];
    return OcrEnsembleArbitrator.selectSkippedInkLines(
      restoration: restoration,
      ocrLines: positioned,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
    );
  }

  List<TesseractLineTask> _buildVerificationTasks({
    required List<int> suspiciousIndices,
    required List<PaddleRecognizedLine> lines,
    required List<RestoredInkLine> skippedLines,
    required int imgW,
    required int imgH,
  }) {
    final tasks = <TesseractLineTask>[];
    for (final idx in suspiciousIndices) {
      final line = lines[idx];
      final x = line.bounds.left.floor().clamp(0, math.max(0, imgW - 1)).toInt();
      final y = line.bounds.top.floor().clamp(0, math.max(0, imgH - 1)).toInt();
      final w = line.bounds.width.ceil().clamp(1, math.max(1, imgW - x)).toInt();
      final h = line.bounds.height.ceil().clamp(1, math.max(1, imgH - y)).toInt();
      final isArabic = line.isArabic || _arabicCharsRegex.hasMatch(line.text);
      tasks.add(
        TesseractLineTask(
          id: 'pad_$idx',
          cropX: x,
          cropY: y,
          cropWidth: w,
          cropHeight: h,
          languages: isArabic ? 'ara' : 'tur',
        ),
      );
    }

    for (int i = 0; i < skippedLines.length; i++) {
      final ink = skippedLines[i];
      tasks.add(
        TesseractLineTask(
          id: 'skip_$i',
          cropX: ink.x,
          cropY: ink.y,
          cropWidth: ink.width,
          cropHeight: ink.height,
          languages: 'ara+tur',
        ),
      );
    }
    return tasks;
  }

  PaddleHybridRefinementResult _applyBatchArbitration({
    required PaddlePageOcrOutput output,
    required List<int> suspiciousIndices,
    required List<RestoredInkLine> skippedLines,
    required TesseractLineVerificationBatchResult batch,
    required DocumentRestorationResult restoration,
    required OcrPrecisionProfile profile,
  }) {
    final updatedLines = List<PaddleRecognizedLine>.from(output.lines);
    int verifiedCount = 0;

    for (final idx in suspiciousIndices) {
      final res = batch.results['pad_$idx'];
      if (res == null || !res.succeeded || res.text.trim().isEmpty) continue;
      final oldLine = updatedLines[idx];
      final isArabic = oldLine.isArabic || _arabicCharsRegex.hasMatch(oldLine.text);

      if (isArabic) {
        final tessConf = (res.confidence / 100.0).clamp(0.0, 1.0);
        if (res.confidence >= 65 &&
            _arabicCharsRegex.hasMatch(res.text) &&
            tessConf > oldLine.confidence) {
          updatedLines[idx] = PaddleRecognizedLine(
            text: res.text.trim(),
            confidence: tessConf,
            bounds: oldLine.bounds,
            isArabic: true,
          );
          verifiedCount++;
        }
        continue;
      }

      final decision = OcrEnsembleArbitrator.arbitrateTurkishLine(
        mlKitText: oldLine.text,
        mlKitConfidence: oldLine.confidence,
        tesseractText: res.text,
        tesseractConfidence: res.confidence,
      );
      if (decision.acceptedTesseract && decision.text.isNotEmpty) {
        updatedLines[idx] = PaddleRecognizedLine(
          text: decision.text,
          confidence: (res.confidence / 100.0).clamp(0.0, 1.0),
          bounds: oldLine.bounds,
          isArabic: false,
        );
        verifiedCount++;
      }
    }

    int recoveredCount = 0;
    for (int i = 0; i < skippedLines.length; i++) {
      final res = batch.results['skip_$i'];
      if (res == null || !res.succeeded) continue;
      final eval = OcrEnsembleArbitrator.evaluateSkippedInkLine(
        tesseractText: res.text,
        tesseractConfidence: res.confidence,
      );
      if (!eval.promote || eval.cleanedText.isEmpty) continue;
      final ink = skippedLines[i];
      updatedLines.add(
        PaddleRecognizedLine(
          text: eval.cleanedText,
          confidence: (res.confidence / 100.0).clamp(0.0, 1.0),
          bounds: Rect.fromLTWH(
            ink.x.toDouble(),
            ink.y.toDouble(),
            ink.width.toDouble(),
            ink.height.toDouble(),
          ),
          isArabic: eval.isArabic,
        ),
      );
      recoveredCount++;
    }

    final avgConf = updatedLines.isEmpty
        ? output.averageConfidence
        : updatedLines.map((l) => l.confidence).reduce((a, b) => a + b) /
            updatedLines.length;

    return PaddleHybridRefinementResult(
      refinedOutput: PaddlePageOcrOutput(
        layoutBoxes: output.layoutBoxes,
        lines: updatedLines,
        imageWidth: output.imageWidth,
        imageHeight: output.imageHeight,
        averageConfidence: avgConf.clamp(0.0, 1.0),
      ),
      verifiedLinesCount: verifiedCount,
      recoveredSkippedInkCount: recoveredCount,
      appliedDeskew: restoration.detectedSkewDeg.abs() >= profile.deskewMinAngleDeg,
      detectedSkewDeg: restoration.detectedSkewDeg,
    );
  }
}
