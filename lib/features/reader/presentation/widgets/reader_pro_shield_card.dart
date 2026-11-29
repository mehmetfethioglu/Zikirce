import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';

/// Prompt card shown in Basic mode when Smart Reflow / OCR / EPUB is gated behind Tahrir Pro.
class ReaderProShieldCard extends StatelessWidget {
  final bool showOriginalPdfFallback;
  final VoidCallback onUnlockPro;
  final VoidCallback onContinueOriginalPdf;

  const ReaderProShieldCard({
    super.key,
    required this.showOriginalPdfFallback,
    required this.onUnlockPro,
    required this.onContinueOriginalPdf,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 90, 24, 140),
        child: Semantics(
          container: true,
          label: 'Akıllı Reflow, OCR ve EPUB — Tahrir Pro erişim kartı',
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.amberGold.withValues(alpha: 0.55),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: AppColors.amberGold.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.amberGold,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Akıllı Reflow, OCR & EPUB/MD — Tahrir Pro',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.literata(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Temel kullanımda kitaplarınızı Orijinal PDF görünümünde ücretsiz okuyabilir ve günlük serinizi takip edebilirsiniz. Akıllı Parşömen Akışı, 300 DPI OCR, Zemberek tashih ve X-Ray modu için Tahrir Pro\'ya geçebilir veya 3 ödüllü reklamla 24 saat ücretsiz Pro açabilirsiniz.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    height: 1.48,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.76),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.terracotta,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onUnlockPro,
                  icon: const Icon(Icons.workspace_premium_rounded, size: 19),
                  label: Text(
                    '✨ Pro Aç • veya 3 Reklamla 24s Pro',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (showOriginalPdfFallback) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: onContinueOriginalPdf,
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: Text(
                      '📄 Orijinal PDF Görünümünde Ücretsiz Okumaya Devam Et',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
