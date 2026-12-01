import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';

/// İbadet Karnesi paylaşım modalı üst tutamaç ve başlık satırı.
class QuickStatsShareHeader extends StatelessWidget {
  final bool isDark;
  final VoidCallback onClose;

  const QuickStatsShareHeader({
    super.key,
    required this.isDark,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 4.5,
          decoration: BoxDecoration(
            color: isDark ? Colors.white24 : Colors.black12,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.insights_rounded,
                  color: AppColors.gold500,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'İbadet Karnesi Paylaş',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
            IconButton(
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded),
              color: isDark ? Colors.white54 : Colors.black54,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ],
    );
  }
}

/// İbadet Karnesi görsel ve düz metin paylaşım butonları.
class QuickStatsShareActions extends StatelessWidget {
  final bool isDark;
  final bool isGeneratingImage;
  final VoidCallback onShareImage;
  final VoidCallback onShareText;

  const QuickStatsShareActions({
    super.key,
    required this.isDark,
    required this.isGeneratingImage,
    required this.onShareImage,
    required this.onShareText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold500,
              foregroundColor: Colors.black,
              elevation: 4,
              shadowColor: AppColors.gold500.withValues(alpha: 0.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: isGeneratingImage ? null : onShareImage,
            child: isGeneratingImage
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.black,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.photo_library_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Görsel Olarak Paylaş',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onShareText,
          icon: Icon(
            Icons.text_fields_rounded,
            size: 16,
            color: isDark ? Colors.white60 : Colors.black54,
          ),
          label: Text(
            'Düz Metin Olarak Paylaş',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ),
      ],
    );
  }
}
