import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../ocr/domain/cloud_vision_ocr_service.dart';

/// Opens live barcode scanner bottom sheet and invokes [onBarcodeDetected].
void showScannerCameraModal(
  BuildContext context, {
  required ValueChanged<String> onBarcodeDetected,
}) {
  bool isScanning = true;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (modalCtx) => Container(
      height: MediaQuery.of(modalCtx).size.height * 0.82,
      decoration: BoxDecoration(
        color: modalCtx.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: modalCtx.textSecondaryColor.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Canlı Barkod Tarayıcı',
                  style: TextStyle(
                    color: modalCtx.textPrimaryColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: modalCtx.textSecondaryColor),
                  onPressed: () => Navigator.pop(modalCtx),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  onDetect: (capture) {
                    if (!isScanning) return;
                    for (final barcode in capture.barcodes) {
                      if (barcode.rawValue != null) {
                        isScanning = false;
                        Navigator.pop(modalCtx);
                        onBarcodeDetected(barcode.rawValue!);
                        break;
                      }
                    }
                  },
                ),
                Center(
                  child: Container(
                    width: 240,
                    height: 180,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: modalCtx.accentPrimary,
                        width: 2.5,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Opens bottom sheet allowing user to capture or pick an ingredient label photo.
void showScannerOcrSourceSheet(
  BuildContext context, {
  required ValueChanged<ImageSource> onPickSource,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: context.textSecondaryColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Etiket OCR Analizi',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'İçindekiler kısmını fotoğraflayarak anında katkı ve skor analizi yapın.',
              style: TextStyle(
                color: context.textSecondaryColor,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onPickSource(ImageSource.camera);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.accentPrimary,
                      foregroundColor: context.onAccentPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: const Text(
                      'Kamerayla Çek',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onPickSource(ImageSource.gallery);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.textPrimaryColor,
                      side: BorderSide(color: context.cardBorderColor),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text(
                      'Galeriden Seç',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Extracts ingredient label text via Cloud Vision OCR with on-device ML Kit fallback.
class ScannerLabelOcrHelper {
  static Future<String?> extractText(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 82,
    );
    if (image == null) return null;

    String rawText = '';
    try {
      final Uint8List bytes = await image.readAsBytes();
      final cloudRes = await CloudVisionOcrService.instance
          .analyzeProductLabelBytes(bytes, mode: 'INGREDIENTS');
      if (cloudRes != null && cloudRes.ingredientsText.isNotEmpty) {
        rawText = cloudRes.ingredientsText.trim();
      }
    } catch (e) {
      debugPrint('ScannerLabelOcrHelper cloud OCR fallback note: $e');
    }

    if (rawText.isEmpty) {
      final inputImage = InputImage.fromFilePath(image.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final RecognizedText recognizedText =
            await textRecognizer.processImage(inputImage);
        rawText = recognizedText.text.trim();
      } finally {
        await textRecognizer.close();
      }
    }

    return rawText;
  }
}
