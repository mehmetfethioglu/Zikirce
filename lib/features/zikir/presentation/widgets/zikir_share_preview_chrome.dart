import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/share_card_data_helper.dart';
import 'zikir_share_card_widget.dart';
import 'zikir_share_studio_chips.dart';
import 'zikir_share_studio_controls.dart';

class SharePreviewModalHeader extends StatelessWidget {
  final bool isDark;
  final VoidCallback onClose;

  const SharePreviewModalHeader({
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
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.share_rounded,
                  color: AppColors.gold500,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'Manevi Paylaşım Kartı',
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

class SharePreviewBottomActions extends StatelessWidget {
  final bool isDark;
  final bool isGeneratingImage;
  final VoidCallback onShareImage;
  final VoidCallback onShareText;

  const SharePreviewBottomActions({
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
          height: 50,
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
        const SizedBox(height: 4),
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

class SharePreviewControlsGroup extends StatelessWidget {
  final bool isDark;
  final bool isTurkish;
  final List<ShareGoalPreset> presets;
  final String activePresetId;
  final SpiritualQuote activeQuote;
  final ZikirShareCardFormat selectedFormat;
  final bool showArabicText;
  final bool showCounterStats;
  final VoidCallback onClose;
  final ValueChanged<ShareGoalPreset> onSelectPreset;
  final VoidCallback onRandomize;
  final VoidCallback onOpenPicker;
  final ValueChanged<ZikirShareCardFormat> onSelectFormat;
  final VoidCallback onToggleArabic;
  final VoidCallback onToggleCounter;

  const SharePreviewControlsGroup({
    super.key,
    required this.isDark,
    required this.isTurkish,
    required this.presets,
    required this.activePresetId,
    required this.activeQuote,
    required this.selectedFormat,
    required this.showArabicText,
    required this.showCounterStats,
    required this.onClose,
    required this.onSelectPreset,
    required this.onRandomize,
    required this.onOpenPicker,
    required this.onSelectFormat,
    required this.onToggleArabic,
    required this.onToggleCounter,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SharePreviewModalHeader(isDark: isDark, onClose: onClose),
        const SizedBox(height: 6),
        ShareGoalPresetsStrip(
          presets: presets,
          activePresetId: activePresetId,
          isDark: isDark,
          isTurkish: isTurkish,
          onSelectPreset: onSelectPreset,
        ),
        const SizedBox(height: 8),
        ShareQuoteControlBar(
          activeQuote: activeQuote,
          onRandomize: onRandomize,
          onOpenPicker: onOpenPicker,
          isDark: isDark,
          compact: true,
        ),
        const SizedBox(height: 8),
        ShareFormatAndTogglesBar(
          selectedFormat: selectedFormat,
          showArabicText: showArabicText,
          showCounterStats: showCounterStats,
          isDark: isDark,
          onSelectFormat: onSelectFormat,
          onToggleArabic: onToggleArabic,
          onToggleCounter: onToggleCounter,
        ),
      ],
    );
  }
}
