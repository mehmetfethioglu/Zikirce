import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../data/datasources/database_helper.dart';
import '../../reader/services/paddle_ocr_model_manager.dart';
import 'ocr_precision_settings_tile.dart';

/// Atomic Settings card for offline AI OCR engines (`PP-DocLayout-S + PP-OCRv5`),
/// OCR precision profiles, Tesseract 5 second-opinion pack, and OCR cache reset.
class SettingsOcrCard extends StatelessWidget {
  const SettingsOcrCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ValueListenableBuilder<PaddleOcrModelState>(
        valueListenable: PaddleOcrModelManager.instance.stateNotifier,
        builder: (context, modelState, _) {
          final isReady = modelState.status == PaddleOcrDownloadStatus.ready;
          final isDownloading =
              modelState.status == PaddleOcrDownloadStatus.downloading;
          final pct = (modelState.progress * 100).round();
          final subtitleText = switch (modelState.status) {
            PaddleOcrDownloadStatus.ready =>
              'Hazır (~24,6 MB) • Mizanpaj (PP-DocLayout-S) + Latin & Arapça PP-OCRv5 aktif',
            PaddleOcrDownloadStatus.downloading =>
              'İndiriliyor %$pct (${modelState.activeAssetId ?? 'onnx'})...',
            PaddleOcrDownloadStatus.failed =>
              'İndirme hatası: ${modelState.errorMessage ?? 'Tekrar deneyin'}',
            PaddleOcrDownloadStatus.notDownloaded =>
              'Eski PDF\'lerde başlık, sütun, dipnot ve Arapça akışı için ~25 MB tek seferlik paket',
          };

          return Column(
            children: [
              ListTile(
                leading: Icon(
                  isReady
                      ? Icons.auto_awesome_rounded
                      : Icons.cloud_download_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Yeni Nesil Çevrimdışı OCR (PP-DocLayout + PP-OCRv5)',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  subtitleText,
                  style: GoogleFonts.inter(fontSize: 11.5),
                ),
                trailing: isDownloading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        isReady
                            ? Icons.verified_rounded
                            : Icons.download_rounded,
                        color: isReady
                            ? const Color(0xFF10B981)
                            : theme.colorScheme.primary,
                      ),
                onTap: isDownloading
                    ? null
                    : () => _downloadPaddleModels(context),
              ),
              if (isReady) ...[
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.cleaning_services_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'Eski OCR Önbelleğini Temizle (Yeniden Tara)',
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Daha önce taranmış sayfaları yeni mizanpaj motoruyla yeniden işler',
                    style: GoogleFonts.inter(fontSize: 11.5),
                  ),
                  onTap: () => _clearOcrCache(context),
                ),
              ],
              const Divider(height: 1),
              const OcrPrecisionSettingsTile(),
            ],
          );
        },
      ),
    );
  }

  Future<void> _downloadPaddleModels(BuildContext context) async {
    final ok = await PaddleOcrModelManager.instance.ensureModelsDownloaded();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? '✅ Çevrimdışı PP-DocLayout + PP-OCRv5 motoru doğrulandı ve etkinleştirildi!'
                : '⚠️ Model indirilemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.',
          ),
        ),
      );
    }
  }

  Future<void> _clearOcrCache(BuildContext context) async {
    final cleared = await DatabaseHelper.instance.clearAllScannedOcrCache();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '🧹 $cleared sayfalık eski OCR önbelleği temizlendi.',
          ),
        ),
      );
    }
  }
}
