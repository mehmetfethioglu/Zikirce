import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/haptic_service.dart';
import 'hatim_detail_sheet_footer.dart';
import 'hatim_detail_sheet_header_metrics.dart';

/// Hatim ve Mukabele Detay & İstatistik Bottom Sheet'i
class HatimDetailBottomSheet extends StatelessWidget {
  final Hatim hatim;
  final int currentPage;
  final int progressPercent;
  final int todayPages;
  final DateTime? lastReadDate;
  final bool isMukabele;
  final Color accentColor;
  final VoidCallback onContinue;

  const HatimDetailBottomSheet({
    super.key,
    required this.hatim,
    required this.currentPage,
    required this.progressPercent,
    required this.todayPages,
    required this.lastReadDate,
    required this.isMukabele,
    required this.accentColor,
    required this.onContinue,
  });

  static Future<void> show({
    required BuildContext context,
    required Hatim hatim,
    required int currentPage,
    required int progressPercent,
    required int todayPages,
    required DateTime? lastReadDate,
    required bool isMukabele,
    required Color accentColor,
    required VoidCallback onContinue,
  }) {
    HapticService.selectionClick();
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HatimDetailBottomSheet(
        hatim: hatim,
        currentPage: currentPage,
        progressPercent: progressPercent,
        todayPages: todayPages,
        lastReadDate: lastReadDate,
        isMukabele: isMukabele,
        accentColor: accentColor,
        onContinue: onContinue,
      ),
    );
  }

  String? _computeEstimatedFinishText(int remainingPages) {
    if (remainingPages == 0) return 'Hatm-i Şerif Tamamlandı! 🎉';
    if (todayPages > 0) {
      final daysLeft = (remainingPages / todayPages).ceil();
      return 'Bu tempoyla (~$todayPages s/gün): $daysLeft gün kaldı';
    }
    if (hatim.targetDate != null) {
      final daysLeft = hatim.targetDate!.difference(DateTime.now()).inDays;
      if (daysLeft > 0) {
        final neededPerDay = (remainingPages / daysLeft).ceil();
        return 'Hedefe $daysLeft gün kaldı (Günde ~$neededPerDay sayfa)';
      }
    }
    return null;
  }

  String _formatLastRead(DateTime? date) {
    if (date == null) return 'Bugün';
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return 'Bugün';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      return 'Dün';
    }
    return '${date.day}.${date.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2128) : Colors.white;
    final completedPages = hatim.completedPages.clamp(0, 604);
    final remainingPages = (604 - completedPages).clamp(0, 604);
    final currentJuz = SurahDataProvider.getJuzForPage(currentPage);
    final pageInJuz =
        (currentPage - SurahDataProvider.getJuzStartPage(currentJuz) + 1)
            .clamp(1, 20);

    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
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
        child: _HatimDetailSheetBody(
          hatim: hatim,
          currentPage: currentPage,
          progressPercent: progressPercent,
          todayPages: todayPages,
          isMukabele: isMukabele,
          accentColor: accentColor,
          completedPages: completedPages,
          remainingPages: remainingPages,
          currentJuz: currentJuz,
          pageInJuz: pageInJuz,
          lastReadLabel: _formatLastRead(lastReadDate),
          estimatedFinishText: _computeEstimatedFinishText(remainingPages),
          cardBg: cardBg,
          primaryText:
              isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27),
          secondaryText:
              isDark ? const Color(0xFFA89888) : const Color(0xFF506861),
          surfaceBg:
              isDark ? const Color(0xFF272C35) : const Color(0xFFF3F7F5),
          borderStroke:
              isDark ? const Color(0xFF353C48) : const Color(0xFFDEE9E5),
          onContinue: onContinue,
        ),
      ),
    );
  }
}

class _HatimDetailSheetBody extends StatelessWidget {
  final Hatim hatim;
  final int currentPage;
  final int progressPercent;
  final int todayPages;
  final bool isMukabele;
  final Color accentColor;
  final int completedPages;
  final int remainingPages;
  final int currentJuz;
  final int pageInJuz;
  final String lastReadLabel;
  final String? estimatedFinishText;
  final Color cardBg;
  final Color primaryText;
  final Color secondaryText;
  final Color surfaceBg;
  final Color borderStroke;
  final VoidCallback onContinue;

  const _HatimDetailSheetBody({
    required this.hatim,
    required this.currentPage,
    required this.progressPercent,
    required this.todayPages,
    required this.isMukabele,
    required this.accentColor,
    required this.completedPages,
    required this.remainingPages,
    required this.currentJuz,
    required this.pageInJuz,
    required this.lastReadLabel,
    required this.estimatedFinishText,
    required this.cardBg,
    required this.primaryText,
    required this.secondaryText,
    required this.surfaceBg,
    required this.borderStroke,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HatimDetailHeader(
            title: hatim.title,
            progressPercent: progressPercent,
            isMukabele: isMukabele,
            accentColor: accentColor,
            primaryTextColor: primaryText,
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (completedPages / 604.0).clamp(0.01, 1.0),
              minHeight: 8,
              backgroundColor: surfaceBg,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 16),
          HatimDetailMetricsGrid(
            completedPages: completedPages,
            remainingPages: remainingPages,
            currentJuz: currentJuz,
            pageInJuz: pageInJuz,
            todayPages: todayPages,
            lastReadLabel: lastReadLabel,
            createdAt: hatim.createdAt,
            estimatedFinishText: estimatedFinishText,
            accentColor: accentColor,
            surfaceBg: surfaceBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryText,
            secondaryTextColor: secondaryText,
          ),
          const SizedBox(height: 20),
          HatimJuzProgressGrid(
            completedPages: completedPages,
            accentColor: accentColor,
            cardBg: cardBg,
            surfaceBg: surfaceBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryText,
            secondaryTextColor: secondaryText,
          ),
          const SizedBox(height: 22),
          HatimDetailActionButtons(
            hatim: hatim,
            completedPages: completedPages,
            currentPage: currentPage,
            isMukabele: isMukabele,
            accentColor: accentColor,
            primaryTextColor: primaryText,
            borderStroke: borderStroke,
            onContinue: onContinue,
          ),
        ],
      ),
    );
  }
}
