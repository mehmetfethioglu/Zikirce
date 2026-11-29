import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/ocr_precision_profile.dart';
import '../domain/paddle_ocr_models.dart';

/// MethodChannel client for native ONNX Runtime (`PP-DocLayout-S` + `PP-OCRv5 Mobile`) inference.
class PaddleOnnxOcrService implements PaddleOnnxOcrGateway {
  static const MethodChannel _channel = MethodChannel(
    'com.akarworks.tahrir/paddle_onnx_ocr',
  );

  static final PaddleOnnxOcrService instance = PaddleOnnxOcrService();

  const PaddleOnnxOcrService();

  static bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  Future<bool> isRuntimeAvailable() async {
    if (!isSupportedPlatform) return false;
    try {
      final res = await _channel.invokeMethod<bool>('isAvailable');
      return res ?? false;
    } catch (e) {
      debugPrint('PaddleOnnxOcrService.isRuntimeAvailable notice: $e');
      return false;
    }
  }

  @override
  Future<PaddlePageOcrOutput> recognizePage({
    required PaddleModelPaths modelPaths,
    required String imagePath,
    double layoutScoreThreshold = 0.35,
    OcrPrecisionProfile? precisionProfile,
  }) async {
    if (!isSupportedPlatform || imagePath.isEmpty) {
      return const PaddlePageOcrOutput.empty();
    }
    final profile =
        precisionProfile ?? OcrPrecisionProfile.forMode(OcrPrecisionMode.balanced);
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'recognizePage',
        <String, dynamic>{
          'imagePath': imagePath,
          ...profile.toNativeArgs(),
          'layoutScoreThreshold': layoutScoreThreshold,
          ...modelPaths.toMap(),
        },
      );
      if (raw == null) {
        return const PaddlePageOcrOutput.empty();
      }
      return PaddlePageOcrOutput.fromMap(raw);
    } on MissingPluginException {
      return const PaddlePageOcrOutput.empty();
    } catch (e) {
      debugPrint('PaddleOnnxOcrService.recognizePage warning: $e');
      return const PaddlePageOcrOutput.empty();
    }
  }
}
