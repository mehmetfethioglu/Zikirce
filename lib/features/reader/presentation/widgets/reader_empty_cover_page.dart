import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/l10n/tahrir_localizations.dart';

/// Fallback card displayed for cover pages, image-only spreads, or empty scanned pages.
class ReaderEmptyCoverPage extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final VoidCallback onOpenOriginalPdf;
  final VoidCallback onNextPage;

  const ReaderEmptyCoverPage({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onOpenOriginalPdf,
    required this.onNextPage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = TahrirLocalizations.of(context);
    final isFirstPage = currentPage == 1;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    isFirstPage
                        ? Icons.menu_book_rounded
                        : Icons.image_outlined,
                    size: 34,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isFirstPage
                    ? 'Kitap Kapağı / Ön Sayfa'
                    : 'Görsel / Taranmış Mizanpaj',
                style: GoogleFonts.literata(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.pageCounter(currentPage, totalPages),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isFirstPage
                    ? 'Bu sayfa kapak görseli veya tipografik mizanpaj içeriyor. Sayfayı orijinal PDF formatında görüntüleyebilir veya okumaya devam etmek için sonraki sayfaya geçebilirsiniz.'
                    : 'Bu sayfada seçilebilir metin bulunamadı (taranmış sayfa, resim veya boş sayfa). Orijinal PDF görünümünde tam detaylı inceleyebilirsiniz.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  height: 1.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: Text(l10n.originalPdfView),
                    onPressed: onOpenOriginalPdf,
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(l10n.nextPage),
                    onPressed: onNextPage,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.swipe,
                    size: 16,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Sayfa çevirmek için ekranda kaydırın (Swipe)',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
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
}
