import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../gamification/models/badge_models.dart';
import '../../../gamification/providers/gamification_refresh_triggers.dart';
import 'quran_quick_access_bottom_sheets.dart';

typedef OpenMushafPageCallback = void Function(
  int page, {
  SureItem? targetSurah,
  String? streakKey,
});

class CustomBadgeStreakCard extends ConsumerWidget {
  final CustomQuranBadge badge;
  final OpenMushafPageCallback onOpenMushaf;

  const CustomBadgeStreakCard({
    super.key,
    required this.badge,
    required this.onOpenMushaf,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    int targetPage = 1;
    SureItem? targetSurah;

    if (badge.scope == 'Surah') {
      final surahId = int.tryParse(badge.scopeValue);
      if (surahId != null) {
        targetSurah = SurahDataProvider.getSurahById(surahId);
        if (targetSurah != null) targetPage = targetSurah.startPage;
      }
    } else if (badge.scope == 'Juz') {
      final juzNo = int.tryParse(badge.scopeValue);
      if (juzNo != null && juzNo >= 1 && juzNo <= 30) {
        targetPage = juzNo == 1 ? 1 : ((juzNo - 1) * 20) + 2;
      }
    } else if (badge.scope == 'Page') {
      final pageNo = int.tryParse(badge.scopeValue);
      if (pageNo != null && pageNo >= 1 && pageNo <= 604) targetPage = pageNo;
    }

    final glow = badge.glowColor;
    final bgGradient = [
      glow.withValues(alpha: 0.85),
      Color.lerp(glow, Colors.black, 0.45) ?? const Color(0xFF064E3B),
    ];
    final displayReads =
        badge.totalReadCount > 0 ? badge.totalReadCount : badge.currentStreak;
    final String subtitle;
    if (badge.dailyTarget > 1) {
      subtitle =
          'Bugün: ${badge.todayReadCount}/${badge.dailyTarget} • 🔥 ${badge.currentStreak} Gün';
    } else if (badge.currentStreak > 1) {
      subtitle = '🔥 ${badge.currentStreak} Günlük Seri';
    } else if (badge.targetDays <= 0) {
      subtitle = 'Sonsuz Vird';
    } else {
      subtitle = '$displayReads/${badge.targetDays} Okuma';
    }

    return KuranStreakCard(
      title: badge.title,
      subtitle: subtitle,
      icon: badge.iconEmoji,
      badgeText: badge.scopeDisplayName,
      bgGradient: bgGradient,
      readCount: badge.totalReadCount,
      streakDays: badge.currentStreak,
      startPage: targetPage,
      surahId: targetSurah?.id,
      streakKey: 'CustomBadge_${badge.id}',
      targetDays: badge.targetDays,
      dailyTarget: badge.dailyTarget,
      todayReadCount: badge.todayReadCount,
      customBadge: badge,
      onOpenMushaf: onOpenMushaf,
    );
  }
}

class KuranStreakCard extends ConsumerWidget {
  final String title;
  final String subtitle;
  final String icon;
  final String badgeText;
  final List<Color> bgGradient;
  final int readCount;
  final int streakDays;
  final int startPage;
  final int? surahId;
  final String? streakKey;
  final int targetDays;
  final int dailyTarget;
  final int todayReadCount;
  final CustomQuranBadge? customBadge;
  final OpenMushafPageCallback onOpenMushaf;

  const KuranStreakCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeText,
    required this.bgGradient,
    this.readCount = 0,
    required this.streakDays,
    required this.startPage,
    this.surahId,
    this.streakKey,
    this.targetDays = 40,
    this.dailyTarget = 1,
    this.todayReadCount = 0,
    this.customBadge,
    required this.onOpenMushaf,
  });

  void _startReading() => onOpenMushaf(
        startPage,
        targetSurah: surahId != null ? SurahDataProvider.getSurahById(surahId!) : null,
        streakKey: streakKey,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayCount = readCount > 0 ? readCount : streakDays;
    final isInfinite = targetDays <= 0;
    final progressValue = isInfinite
        ? (dailyTarget > 1 ? (todayReadCount / dailyTarget.toDouble()).clamp(0.0, 1.0) : 1.0)
        : (displayCount / targetDays.toDouble()).clamp(0.0, 1.0);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => SurahStreakDetailBottomSheet.show(
          context: context,
          title: title,
          subtitle: subtitle,
          icon: icon,
          badgeText: badgeText,
          bgGradient: bgGradient,
          readCount: displayCount,
          streakDays: streakDays,
          targetDays: targetDays,
          dailyTarget: dailyTarget,
          todayReadCount: todayReadCount,
          customBadge: customBadge,
          onBadgeUpdated: () =>
              ref.read(badgeRefreshTriggerProvider.notifier).state++,
          onStartReading: _startReading,
        ),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 160,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: bgGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: bgGradient.first.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StreakCardTopRow(icon: icon, badgeText: badgeText),
              _StreakCardMidColumn(
                label: isInfinite
                    ? '$title • $displayCount Okuma'
                    : '$title • $displayCount/$targetDays Okuma',
                subtitle: subtitle,
              ),
              _StreakCardBottomRow(
                accentColor: bgGradient.first,
                progressValue: progressValue,
                onStartReading: _startReading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakCardTopRow extends StatelessWidget {
  final String icon;
  final String badgeText;

  const _StreakCardTopRow({required this.icon, required this.badgeText});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            badgeText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              color: Colors.white70,
            ),
          ),
        ),
        const SizedBox(width: 44),
      ],
    );
  }
}

class _StreakCardMidColumn extends StatelessWidget {
  final String label;
  final String subtitle;

  const _StreakCardMidColumn({required this.label, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 9, color: Colors.white70),
        ),
      ],
    );
  }
}

class _StreakCardBottomRow extends StatelessWidget {
  final Color accentColor;
  final double progressValue;
  final VoidCallback onStartReading;

  const _StreakCardBottomRow({
    required this.accentColor,
    required this.progressValue,
    required this.onStartReading,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onStartReading,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                'Oku ↗',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 4,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}
