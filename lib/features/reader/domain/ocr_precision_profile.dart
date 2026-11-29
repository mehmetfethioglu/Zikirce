import 'package:flutter/foundation.dart';

/// User-selectable OCR precision tier balancing scan speed vs. deep accuracy.
enum OcrPrecisionMode {
  balanced('balanced'),
  highPrecision('high_precision');

  final String storageKey;

  const OcrPrecisionMode(this.storageKey);

  static OcrPrecisionMode fromStorageKey(String? raw) {
    if (raw == highPrecision.storageKey) {
      return OcrPrecisionMode.highPrecision;
    }
    return OcrPrecisionMode.balanced;
  }
}

/// Immutable OCP profile configuration governing PDF rasterization, DBNet
/// detection thresholds, layout filtering, deskew, and Tesseract arbitration.
@immutable
class OcrPrecisionProfile {
  final OcrPrecisionMode mode;
  final String engineTag;
  final int renderDpi;
  final double maxRenderSide;
  final bool useLosslessPng;
  final int dbNetMaxSide;
  final double dbNetBoxThresh;
  final double dbNetThresh;
  final double layoutScoreThreshold;
  final double layoutSkipScoreThreshold;
  final bool enableDeskew;
  final double deskewMinAngleDeg;
  final bool enableFullRestoration;
  final bool enableTesseractSecondOpinion;
  final double tesseractSuspiciousConfThresh;
  final bool recoverMissedInk;

  const OcrPrecisionProfile({
    required this.mode,
    required this.engineTag,
    required this.renderDpi,
    required this.maxRenderSide,
    required this.useLosslessPng,
    required this.dbNetMaxSide,
    required this.dbNetBoxThresh,
    required this.dbNetThresh,
    required this.layoutScoreThreshold,
    required this.layoutSkipScoreThreshold,
    required this.enableDeskew,
    required this.deskewMinAngleDeg,
    required this.enableFullRestoration,
    required this.enableTesseractSecondOpinion,
    required this.tesseractSuspiciousConfThresh,
    required this.recoverMissedInk,
  });

  static const OcrPrecisionProfile balanced = OcrPrecisionProfile(
    mode: OcrPrecisionMode.balanced,
    engineTag: 'paddle_onnx_v5',
    renderDpi: 240,
    maxRenderSide: 2400.0,
    useLosslessPng: false,
    dbNetMaxSide: 1280,
    dbNetBoxThresh: 0.42,
    dbNetThresh: 0.25,
    layoutScoreThreshold: 0.35,
    layoutSkipScoreThreshold: 0.55,
    enableDeskew: true,
    deskewMinAngleDeg: 0.8,
    enableFullRestoration: false,
    enableTesseractSecondOpinion: true,
    tesseractSuspiciousConfThresh: 0.78,
    recoverMissedInk: false,
  );

  static const OcrPrecisionProfile highPrecision = OcrPrecisionProfile(
    mode: OcrPrecisionMode.highPrecision,
    engineTag: 'paddle_onnx_v5_hq',
    renderDpi: 300,
    maxRenderSide: 3200.0,
    useLosslessPng: true,
    dbNetMaxSide: 1600,
    dbNetBoxThresh: 0.36,
    dbNetThresh: 0.22,
    layoutScoreThreshold: 0.35,
    layoutSkipScoreThreshold: 0.60,
    enableDeskew: true,
    deskewMinAngleDeg: 0.5,
    enableFullRestoration: true,
    enableTesseractSecondOpinion: true,
    tesseractSuspiciousConfThresh: 0.88,
    recoverMissedInk: true,
  );

  static const Map<OcrPrecisionMode, OcrPrecisionProfile> registry = {
    OcrPrecisionMode.balanced: balanced,
    OcrPrecisionMode.highPrecision: highPrecision,
  };

  static OcrPrecisionProfile forMode(OcrPrecisionMode mode) {
    return registry[mode] ?? balanced;
  }

  Map<String, dynamic> toNativeArgs() => {
        'layoutScoreThreshold': layoutScoreThreshold,
        'dbNetMaxSide': dbNetMaxSide,
        'dbNetBoxThresh': dbNetBoxThresh,
        'dbNetThresh': dbNetThresh,
        'layoutSkipScoreThreshold': layoutSkipScoreThreshold,
      };
}
