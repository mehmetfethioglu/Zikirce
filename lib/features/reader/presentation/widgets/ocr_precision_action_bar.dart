import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

/// Atomic DIP action bar displaying the active OCR engine badge and providing
/// standard vs. single-page 300 DPI Deep Proofread ("Derin Tashih") actions.
class OcrPrecisionActionBar extends ConsumerWidget {
  final String ocrEngineKey;
  final String engineDisplayName;
  final bool isLoading;
  final VoidCallback onStandardRescan;
  final VoidCallback onDeepProofread;

  const OcrPrecisionActionBar({
    required this.ocrEngineKey,
    required this.engineDisplayName,
    required this.isLoading,
    required this.onStandardRescan,
    required this.onDeepProofread,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isPaddle = ocrEngineKey.startsWith('paddle_onnx_v5');
    final isHighPrecision = ocrEngineKey == 'paddle_onnx_v5_hq';

    final badgeColor = isHighPrecision
        ? const Color(0xFF0EA5E9)
        : (isPaddle ? const Color(0xFF10B981) : theme.colorScheme.primary);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              engineDisplayName,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: badgeColor,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
                icon: isLoading
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 15),
                label: Text(
                  'AI OCR Tara',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: isLoading ? null : onStandardRescan,
              ),
              const SizedBox(width: 6),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
                icon: const Icon(Icons.document_scanner_rounded, size: 15),
                label: Text(
                  'Derin Tashih',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: isLoading ? null : onDeepProofread,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
