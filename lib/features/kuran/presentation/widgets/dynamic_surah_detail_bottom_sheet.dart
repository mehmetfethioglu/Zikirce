import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/haptic_service.dart';
import 'dynamic_surah_sheet_sections.dart';

/// Dinamik Sûre Detay Bottom Sheet'i
class DynamicSurahDetailBottomSheet extends StatelessWidget {
  final DynamicSurahInfo info;
  final VoidCallback onRead;
  final VoidCallback onListen;

  const DynamicSurahDetailBottomSheet({
    super.key,
    required this.info,
    required this.onRead,
    required this.onListen,
  });

  static Future<void> show({
    required BuildContext context,
    required DynamicSurahInfo info,
    required VoidCallback onRead,
    required VoidCallback onListen,
  }) {
    HapticService.selectionClick();
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DynamicSurahDetailBottomSheet(
        info: info,
        onRead: onRead,
        onListen: onListen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2128) : Colors.white;
    final primaryText =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryText =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);
    final surfaceBg =
        isDark ? const Color(0xFF272C35) : const Color(0xFFF3F7F5);
    final borderStroke =
        isDark ? const Color(0xFF353C48) : const Color(0xFFDEE9E5);
    const coralBg = Color(0xFFEF7C65);
    final surahItem = SurahDataProvider.getSurahById(info.surahId);
    final (startP, endP) =
        SurahDataProvider.getSurahDiyanetPageRange(info.surahId);
    final juzNo =
        surahItem?.juzNumber ?? SurahDataProvider.getJuzForPage(info.startPage);

    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SurahDetailHeader(
                info: info,
                arabicName: surahItem?.nameArabic,
                coralBg: coralBg,
                primaryTextColor: primaryText,
              ),
              const SizedBox(height: 18),
              SurahSpecCard(
                surahType: surahItem?.type ?? 'Mekkî',
                ayetCount: surahItem?.ayetSayisi ?? 0,
                juzNo: juzNo,
                startPage: startP,
                endPage: endP,
                surfaceBg: surfaceBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryText,
                secondaryTextColor: secondaryText,
              ),
              const SizedBox(height: 16),
              SurahVirtueCard(
                virtue: info.virtue,
                coralBg: coralBg,
                primaryTextColor: primaryText,
              ),
              const SizedBox(height: 22),
              SurahActionButtons(
                coralBg: coralBg,
                onListen: onListen,
                onRead: onRead,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
