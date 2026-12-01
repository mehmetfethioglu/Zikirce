import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/hatim_duasi_data.dart';
import 'hatim_duasi_dedication_and_completion.dart';
import 'hatim_duasi_header_and_bar.dart';
import 'hatim_duasi_levha_banner.dart';
import 'hatim_duasi_mode_chips.dart';
import 'hatim_duasi_mushaf_sahife.dart';
import 'hatim_duasi_section_cards.dart';

export 'hatim_duasi_mode_chips.dart' show HatimDuasiDisplayMode;

/// Matbû Kur'ân-ı Kerîmlerin sonunda bulunan Hatim Duası Popup / Modal Ekranı.
/// Hem aktif bir hatim bittiğinde otomatik kutlama + dua popup'ı olarak açılır,
/// hem de Zikirce dışında yapılan hatimler için bağımsız (sadece Hatim Duası okuma) modunda kullanılır.
class HatimDuasiModal extends ConsumerStatefulWidget {
  final Hatim? completedHatim;
  final bool isCompletionCelebration;
  final VoidCallback? onRestartHatim;

  const HatimDuasiModal({
    super.key,
    this.completedHatim,
    this.isCompletionCelebration = false,
    this.onRestartHatim,
  });

  static Future<void> show(
    BuildContext context, {
    Hatim? completedHatim,
    bool isCompletionCelebration = false,
    VoidCallback? onRestartHatim,
  }) {
    if (isCompletionCelebration) {
      HapticService.targetReached();
    } else {
      HapticService.selectionClick();
    }

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HatimDuasiModal(
        completedHatim: completedHatim,
        isCompletionCelebration: isCompletionCelebration,
        onRestartHatim: onRestartHatim,
      ),
    );
  }

  @override
  ConsumerState<HatimDuasiModal> createState() => _HatimDuasiModalState();
}

class _HatimDuasiModalState extends ConsumerState<HatimDuasiModal> {
  HatimDuasiDisplayMode _displayMode = HatimDuasiDisplayMode.arabicOnly;
  double _fontScale = 1.0;

  void _changeFontScale(double delta) {
    HapticService.selectionClick();
    setState(() {
      _fontScale = (_fontScale + delta).clamp(0.80, 1.45);
    });
  }

  Future<void> _copyDuaToClipboard() async {
    HapticService.selectionClick();
    await Clipboard.setData(
      ClipboardData(text: HatimDuasiData.buildFullShareText()),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Text('📋 ', style: TextStyle(fontSize: 16)),
            Expanded(
              child: Text(
                'Matbû Kur’ân Hatim Duası panoya kopyalandı.',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F766E),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _completePrayerWithAmin() {
    HapticService.targetReached();
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).pop();
    messenger?.showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Text('🤲 ', style: TextStyle(fontSize: 18)),
            Expanded(
              child: Text(
                'Allah okunan hatm-i şerifi ve yapılan duayı dergâh-ı izzetinde kabul eylesin. Âmin.',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF165241),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final arabicFont = ref.watch(quranFontFamilyProvider);
    final effectiveArabicFontSize =
        (ref.watch(quranFontSizeProvider) * _fontScale).clamp(20.0, 56.0);
    final lineHeight = ref.watch(quranLineHeightProvider);
    final highlightDivineWords = ref.watch(highlightDivineWordsProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);

    final sheetBg = isDark ? const Color(0xFF101317) : const Color(0xFFFBF7EE);
    final cardBg = isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF6);
    final primaryTextColor =
        isDark ? const Color(0xFFF4EFE6) : const Color(0xFF261E17);
    final secondaryTextColor =
        isDark ? const Color(0xFFA59E92) : const Color(0xFF6B5848);
    final goldColor =
        isDark ? const Color(0xFFE5B84B) : const Color(0xFFB57D15);
    final emeraldColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF165241);
    final borderStroke =
        isDark ? const Color(0xFF2D3640) : const Color(0xFFE5DEC9);
    final waqfColor =
        isDark ? const Color(0xFFFF5252) : const Color(0xFFD32F2F);

    final hatim = widget.completedHatim;
    final isMukabele = hatim != null &&
        (hatim.id.startsWith('mukabele_') ||
            hatim.title.toLowerCase().contains('mukabele'));

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border.all(
          color: goldColor.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: goldColor.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            HatimDuasiTopHeader(
              hatimTitle: hatim?.title,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              goldColor: goldColor,
              onChangeFontScale: _changeFontScale,
              onClose: () => Navigator.of(context).pop(),
            ),
            HatimDuasiModeChipsBar(
              displayMode: _displayMode,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              onSelectMode: (mode) => setState(() => _displayMode = mode),
            ),
            const SizedBox(height: 6),
            Divider(height: 1, color: borderStroke),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                children: [
                  if (hatim != null)
                    HatimDuasiCompletionBanner(
                      hatimTitle: hatim.title,
                      isMukabele: isMukabele,
                      isCompletionCelebration: widget.isCompletionCelebration,
                    ),
                  if (_displayMode == HatimDuasiDisplayMode.arabicOnly)
                    HatimDuasiMatbuSahifeCard(
                      isDark: isDark,
                      arabicFont: arabicFont,
                      fontScale: _fontScale,
                      effectiveFontSize: effectiveArabicFontSize,
                      lineHeight: lineHeight,
                      isBoldArabic: isBoldArabic,
                      highlightDivineWords: highlightDivineWords,
                      primaryTextColor: primaryTextColor,
                      waqfColor: waqfColor,
                    )
                  else ...[
                    HatimDuasiSerlevhaHeader(
                      isDark: isDark,
                      arabicFont: arabicFont,
                      fontScale: _fontScale,
                      goldColor: goldColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                    for (final section in HatimDuasiData.sections)
                      HatimDuasiSectionCard(
                        section: section,
                        displayMode: _displayMode,
                        arabicFont: arabicFont,
                        effectiveArabicFontSize: effectiveArabicFontSize,
                        lineHeight: lineHeight,
                        fontScale: _fontScale,
                        isBoldArabic: isBoldArabic,
                        highlightDivineWords: highlightDivineWords,
                        isDark: isDark,
                        cardBg: cardBg,
                        primaryTextColor: primaryTextColor,
                        secondaryTextColor: secondaryTextColor,
                        goldColor: goldColor,
                        emeraldColor: emeraldColor,
                        borderStroke: borderStroke,
                        waqfColor: waqfColor,
                      ),
                  ],
                  HatimDuasiDedicationFooter(
                    emeraldColor: emeraldColor,
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                    fontScale: _fontScale,
                  ),
                ],
              ),
            ),
            HatimDuasiBottomActionBar(
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              goldColor: goldColor,
              emeraldColor: emeraldColor,
              onCopy: _copyDuaToClipboard,
              onRestartHatim: widget.onRestartHatim,
              onCompleteWithAmin: _completePrayerWithAmin,
            ),
          ],
        ),
      ),
    );
  }
}
