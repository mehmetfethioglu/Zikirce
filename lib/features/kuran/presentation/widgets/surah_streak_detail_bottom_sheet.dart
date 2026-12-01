import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../gamification/models/badge_models.dart';
import 'surah_streak_progress_views.dart';
import 'surah_streak_sheet_sections.dart';

/// Dinamik Kur'an Okuma Rozetleri & Sure Streaks Detay Bottom Sheet'i
class SurahStreakDetailBottomSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final String icon;
  final String badgeText;
  final List<Color> bgGradient;
  final int readCount;
  final int streakDays;
  final int targetDays;
  final int dailyTarget;
  final int todayReadCount;
  final CustomQuranBadge? customBadge;
  final VoidCallback? onBadgeUpdated;
  final VoidCallback onStartReading;

  const SurahStreakDetailBottomSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeText,
    required this.bgGradient,
    this.readCount = 0,
    required this.streakDays,
    this.targetDays = 40,
    this.dailyTarget = 1,
    this.todayReadCount = 0,
    this.customBadge,
    this.onBadgeUpdated,
    required this.onStartReading,
  });

  static Future<void> show({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String icon,
    required String badgeText,
    required List<Color> bgGradient,
    int readCount = 0,
    required int streakDays,
    int targetDays = 40,
    int dailyTarget = 1,
    int todayReadCount = 0,
    CustomQuranBadge? customBadge,
    VoidCallback? onBadgeUpdated,
    required VoidCallback onStartReading,
  }) {
    HapticService.selectionClick();
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SurahStreakDetailBottomSheet(
        title: title,
        subtitle: subtitle,
        icon: icon,
        badgeText: badgeText,
        bgGradient: bgGradient,
        readCount: readCount,
        streakDays: streakDays,
        targetDays: targetDays,
        dailyTarget: dailyTarget,
        todayReadCount: todayReadCount,
        customBadge: customBadge,
        onBadgeUpdated: onBadgeUpdated,
        onStartReading: onStartReading,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2128) : Colors.white;
    final accentColor = bgGradient.first;
    final displayCount = readCount > 0 ? readCount : streakDays;
    final isInfinite = targetDays <= 0;
    final progressPct = isInfinite
        ? (dailyTarget > 1
            ? ((todayReadCount / dailyTarget) * 100).clamp(0, 100).toInt()
            : 100)
        : ((displayCount / targetDays) * 100).clamp(0, 100).toInt();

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
        child: _StreakDetailSheetBody(
          title: title,
          subtitle: subtitle,
          icon: icon,
          badgeText: badgeText,
          bgGradient: bgGradient,
          streakDays: streakDays,
          targetDays: targetDays,
          dailyTarget: dailyTarget,
          todayReadCount: todayReadCount,
          customBadge: customBadge,
          onBadgeUpdated: onBadgeUpdated,
          onStartReading: onStartReading,
          displayCount: displayCount,
          isInfinite: isInfinite,
          progressPct: progressPct,
          remainingDays:
              isInfinite ? 0 : (targetDays - displayCount).clamp(0, targetDays),
          accentColor: accentColor,
          cardBg: cardBg,
          primaryText:
              isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27),
          secondaryText:
              isDark ? const Color(0xFFA89888) : const Color(0xFF506861),
          surfaceBg:
              isDark ? const Color(0xFF272C35) : const Color(0xFFF3F7F5),
          borderStroke:
              isDark ? const Color(0xFF353C48) : const Color(0xFFDEE9E5),
        ),
      ),
    );
  }
}

class _StreakDetailSheetBody extends StatelessWidget {
  final String title;
  final String subtitle;
  final String icon;
  final String badgeText;
  final List<Color> bgGradient;
  final int streakDays;
  final int targetDays;
  final int dailyTarget;
  final int todayReadCount;
  final CustomQuranBadge? customBadge;
  final VoidCallback? onBadgeUpdated;
  final VoidCallback onStartReading;
  final int displayCount;
  final bool isInfinite;
  final int progressPct;
  final int remainingDays;
  final Color accentColor;
  final Color cardBg;
  final Color primaryText;
  final Color secondaryText;
  final Color surfaceBg;
  final Color borderStroke;

  const _StreakDetailSheetBody({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeText,
    required this.bgGradient,
    required this.streakDays,
    required this.targetDays,
    required this.dailyTarget,
    required this.todayReadCount,
    required this.customBadge,
    required this.onBadgeUpdated,
    required this.onStartReading,
    required this.displayCount,
    required this.isInfinite,
    required this.progressPct,
    required this.remainingDays,
    required this.accentColor,
    required this.cardBg,
    required this.primaryText,
    required this.secondaryText,
    required this.surfaceBg,
    required this.borderStroke,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SurahStreakHeader(
            title: title,
            icon: icon,
            badgeText: badgeText,
            bgGradient: bgGradient,
            isInfinite: isInfinite,
            progressPct: progressPct,
            customBadge: customBadge,
            onBadgeUpdated: onBadgeUpdated,
            accentColor: accentColor,
            primaryTextColor: primaryText,
          ),
          const SizedBox(height: 14),
          SurahStreakSummaryCard(
            isInfinite: isInfinite,
            displayCount: displayCount,
            targetDays: targetDays,
            streakDays: streakDays,
            dailyTarget: dailyTarget,
            todayReadCount: todayReadCount,
            remainingDays: remainingDays,
            accentColor: accentColor,
            surfaceBg: surfaceBg,
            borderStroke: borderStroke,
            secondaryTextColor: secondaryText,
          ),
          const SizedBox(height: 18),
          SurahStreakProgressSection(
            isInfinite: isInfinite,
            targetDays: targetDays,
            displayCount: displayCount,
            progressPct: progressPct,
            accentColor: accentColor,
            cardBg: cardBg,
            surfaceBg: surfaceBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryText,
            secondaryTextColor: secondaryText,
          ),
          if (dailyTarget > 1) ...[
            const SizedBox(height: 12),
            SurahStreakDailyTargetBanner(
              dailyTarget: dailyTarget,
              todayReadCount: todayReadCount,
              accentColor: accentColor,
            ),
          ],
          const SizedBox(height: 16),
          SurahStreakVirtueCard(
            title: title,
            subtitle: subtitle,
            accentColor: accentColor,
            primaryTextColor: primaryText,
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 3,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              onStartReading();
            },
            icon: const Icon(Icons.auto_stories_rounded, size: 20),
            label: Text(
              'Okumayı Başlat (${displayCount + 1}. Okuma)',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
