import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../reader/domain/ocr_precision_profile.dart';
import '../../reader/presentation/providers/ocr_precision_provider.dart';
import '../../reader/services/tesseract_model_manager.dart';

/// Settings tile allowing users to switch between Balanced and High-Precision
/// OCR scanning profiles and manage the Tesseract 5 second-opinion pack.
class OcrPrecisionSettingsTile extends ConsumerWidget {
  const OcrPrecisionSettingsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final activeMode = ref.watch(ocrPrecisionProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tarama Hassasiyeti (OCR Profili)',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SegmentedButton<OcrPrecisionMode>(
                segments: const [
                  ButtonSegment<OcrPrecisionMode>(
                    value: OcrPrecisionMode.balanced,
                    icon: Icon(Icons.bolt_rounded, size: 16),
                    label: Text('Dengeli'),
                  ),
                  ButtonSegment<OcrPrecisionMode>(
                    value: OcrPrecisionMode.highPrecision,
                    icon: Icon(Icons.document_scanner_rounded, size: 16),
                    label: Text('Yüksek Hassasiyet'),
                  ),
                ],
                selected: {activeMode},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    ref
                        .read(ocrPrecisionProvider.notifier)
                        .setMode(selection.first);
                  }
                },
              ),
              const SizedBox(height: 6),
              Text(
                activeMode == OcrPrecisionMode.highPrecision
                    ? '300 DPI kayıpsız PNG • Eğiklik düzeltme • Genişletilmiş Tesseract 5 & atlanan satır kurtarma'
                    : '240 DPI hızlı tarama • 1280px satır tespiti • Şüpheli satırlarda Tesseract 5 doğrulaması',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        _TesseractSecondOpinionTile(),
      ],
    );
  }
}

class _TesseractSecondOpinionTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<TesseractModelState>(
      valueListenable: TesseractModelManager.instance.stateNotifier,
      builder: (context, tessState, _) {
        final isReady = tessState.status == TesseractModelDownloadStatus.ready;
        final isDownloading =
            tessState.status == TesseractModelDownloadStatus.downloading;
        final pct = (tessState.progress * 100).round();

        final subtitle = switch (tessState.status) {
          TesseractModelDownloadStatus.ready =>
            'Hazır (~19 MB) • Şüpheli Türkçe/Arapça satırlarda Tesseract 5 LSTM ikinci görüşü aktif',
          TesseractModelDownloadStatus.downloading =>
            'İndiriliyor %$pct (${tessState.activeLanguage ?? 'tur/ara'})...',
          TesseractModelDownloadStatus.failed =>
            'İndirme hatası: ${tessState.errorMessage ?? 'Tekrar deneyin'}',
          TesseractModelDownloadStatus.notDownloaded =>
            'Silik veya eksik kelimeler için Tesseract 5 (tur+ara) hibrit doğrulama paketini indir',
        };

        return ListTile(
          leading: Icon(
            isReady ? Icons.verified_user_rounded : Icons.spellcheck_rounded,
            color: isReady ? const Color(0xFF10B981) : theme.colorScheme.primary,
          ),
          title: Text(
            'Tesseract 5 İkinci Görüş Paketi (tur + ara)',
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: GoogleFonts.inter(fontSize: 11.5),
          ),
          trailing: isDownloading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  isReady ? Icons.check_circle_rounded : Icons.download_rounded,
                  color: isReady
                      ? const Color(0xFF10B981)
                      : theme.colorScheme.primary,
                ),
          onTap: isDownloading || isReady
              ? null
              : () async {
                  final ok = await TesseractModelManager.instance
                      .ensureModelsDownloadedInBackground();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? '✅ Tesseract 5 (tur+ara) ikinci görüş paketi hazır.'
                              : '⚠️ Tesseract paketi indirilemedi. Bağlantınızı kontrol edin.',
                        ),
                      ),
                    );
                  }
                },
        );
      },
    );
  }
}
