import 'package:flutter/material.dart';
import '../../domain/kelime_takipli_models.dart';

/// AppBar for KelimeTakipliDinlemeScreen with audio download and view toggles.
class KelimeTakipliAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final TalimTargetType targetType;
  final bool autoAdvancePage;
  final bool isBatchDownloading;
  final bool isCurrentScopeDownloaded;
  final bool showMeal;
  final bool maskingMode;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onBack;
  final VoidCallback onToggleAutoAdvance;
  final VoidCallback onDownloadScope;
  final VoidCallback onToggleMeal;
  final VoidCallback onToggleMasking;
  final VoidCallback onOpenFontSlider;

  const KelimeTakipliAppBar({
    super.key,
    required this.title,
    required this.targetType,
    required this.autoAdvancePage,
    required this.isBatchDownloading,
    required this.isCurrentScopeDownloaded,
    required this.showMeal,
    required this.maskingMode,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onBack,
    required this.onToggleAutoAdvance,
    required this.onDownloadScope,
    required this.onToggleMeal,
    required this.onToggleMasking,
    required this.onOpenFontSlider,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    const accentTeal = Color(0xFF0D9488);

    return AppBar(
      backgroundColor: cardBg,
      elevation: 0,
      scrolledUnderElevation: 2,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new_rounded, color: primaryTextColor, size: 20),
        onPressed: onBack,
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primaryTextColor)),
          const SizedBox(height: 2),
          const Text(
            '🎧 Kelime Takipli Dinleme & Talim',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accentTeal),
          ),
        ],
      ),
      actions: [
        if (targetType == TalimTargetType.page)
          IconButton(
            icon: Icon(
              autoAdvancePage ? Icons.auto_stories_rounded : Icons.menu_book_rounded,
              color: autoAdvancePage ? accentTeal : secondaryTextColor,
              size: 22,
            ),
            tooltip: autoAdvancePage
                ? 'Sonraki Sayfaya Kesintisiz Geçiş: Açık'
                : 'Sonraki Sayfaya Kesintisiz Geçiş: Kapalı',
            onPressed: onToggleAutoAdvance,
          ),
        IconButton(
          icon: isBatchDownloading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: accentTeal))
              : Icon(
                  isCurrentScopeDownloaded ? Icons.download_done_rounded : Icons.download_for_offline_rounded,
                  color: isCurrentScopeDownloaded ? accentTeal : secondaryTextColor,
                  size: 22,
                ),
          tooltip: isCurrentScopeDownloaded ? 'Diyanet Sesleri İndirildi' : 'Bu Bölümün Seslerini İndir',
          onPressed: isBatchDownloading ? null : onDownloadScope,
        ),
        IconButton(
          icon: Icon(
            showMeal ? Icons.auto_stories_rounded : Icons.menu_book_outlined,
            color: showMeal ? accentTeal : secondaryTextColor,
            size: 22,
          ),
          tooltip: 'Türkçe Meal Aç/Kapat',
          onPressed: onToggleMeal,
        ),
        IconButton(
          icon: Icon(
            maskingMode ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            color: maskingMode ? Colors.amber : secondaryTextColor,
            size: 22,
          ),
          tooltip: 'Ezber / Maskeleme Modu',
          onPressed: onToggleMasking,
        ),
        IconButton(
          icon: Icon(Icons.text_fields_rounded, color: primaryTextColor, size: 22),
          tooltip: 'Yazı Boyutu',
          onPressed: onOpenFontSlider,
        ),
      ],
    );
  }
}
