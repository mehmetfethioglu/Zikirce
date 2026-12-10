import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/services/haptic_service.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../ezber/domain/hifz_fsrs_models.dart';
import '../../../../ezber/presentation/screens/hifz_workshop_screen.dart';
import '../../../../ezber/presentation/screens/interactive_talim_screen.dart';
import '../../../../ezber/presentation/screens/memorization_screen.dart';
import '../../../../ezber/providers/ezber_providers.dart';

/// Home Bento card surfacing live hifz rank, memory health, stage counts, and next action.
class BentoHafizlikCard extends ConsumerWidget {
  const BentoHafizlikCard({super.key});

  void _openCenter(BuildContext context) {
    HapticService.selectionClick();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/ezber');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const MemorizationScreen()),
      );
    }
  }

  void _openQuickPractice(BuildContext context, HifzDailyQueue queue) {
    HapticService.selectionClick();
    if (queue.hasDuePages.isNotEmpty) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => InteractiveTalimScreen(
            modeKey: 'Baglama',
            pageNumber: queue.hasDuePages.first.plan.pageId,
          ),
        ),
      );
      return;
    }
    if (queue.pismisPages.isNotEmpty) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => InteractiveTalimScreen(
            modeKey: 'Bosluk',
            pageNumber: queue.pismisPages.first.plan.pageId,
          ),
        ),
      );
      return;
    }
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => HifzWorkshopScreen(pageNumber: queue.hamPageId),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTr = context.l10n.isTurkish;
    final queue = ref.watch(hifzDailyQueueProvider.select((a) => a.valueOrNull));
    final accent = colors.accent;
    final hasDue = (queue?.totalDueCount ?? 0) > 0;
    final alertColor = isDark ? const Color(0xFFFFB300) : const Color(0xFFD97706);
    final headerTint = hasDue ? alertColor : accent;

    return Container(
      key: const Key('bento_hafizlik_card'),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: hasDue ? alertColor.withValues(alpha: 0.55) : colors.borderStroke,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _openCenter(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _HafizlikCardHeader(
                  queue: queue,
                  isTr: isTr,
                  headerTint: headerTint,
                  primaryText: colors.primaryText,
                  secondaryText: colors.secondaryTextAlt,
                ),
                const SizedBox(height: 10),
                _HafizlikStagePillsRow(queue: queue, isDark: isDark),
                const SizedBox(height: 10),
                _HafizlikActionFooter(
                  queue: queue,
                  isTr: isTr,
                  hasDue: hasDue,
                  accent: accent,
                  alertColor: alertColor,
                  surfaceAlt: colors.cardBackgroundAlt,
                  primaryText: colors.primaryText,
                  onActionTap: queue != null
                      ? () => _openQuickPractice(context, queue)
                      : () => _openCenter(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HafizlikCardHeader extends StatelessWidget {
  final HifzDailyQueue? queue;
  final bool isTr;
  final Color headerTint;
  final Color primaryText;
  final Color secondaryText;

  const _HafizlikCardHeader({
    required this.queue,
    required this.isTr,
    required this.headerTint,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final rankLabel = queue != null
        ? '${queue!.rank.emoji} ${queue!.rank.title}'
        : (isTr ? '🌱 Mübtedi-i Hıfz' : '🌱 Hifz Beginner');
    final healthBadge = queue == null || queue!.totalTrackedPages == 0
        ? (isTr ? 'Başla' : 'Start')
        : '%${queue!.memoryHealthPercent}';
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: headerTint.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: const Text('🕌', style: TextStyle(fontSize: 17)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isTr ? 'Hafızlık Rahlesi' : 'Hifz Desk',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: primaryText),
              ),
              Text(
                rankLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: secondaryText),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: headerTint.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            healthBadge,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: headerTint),
          ),
        ),
      ],
    );
  }
}

class _HafizlikStagePillsRow extends StatelessWidget {
  final HifzDailyQueue? queue;
  final bool isDark;

  const _HafizlikStagePillsRow({required this.queue, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final ham = queue?.hamCount ?? 0;
    final pismis = queue?.pismisCount ?? 0;
    final has = queue?.hasCount ?? 0;
    final streak = queue?.hafizlikStreakDays ?? 0;
    return Row(
      children: [
        Expanded(
          child: _MiniStagePill(
            label: '🔴 Ham $ham',
            color: const Color(0xFFEF4444),
            bg: isDark ? const Color(0xFF341F1F) : const Color(0xFFFEF2F2),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _MiniStagePill(
            label: '🟡 Pişmiş $pismis',
            color: const Color(0xFFD97706),
            bg: isDark ? const Color(0xFF332B19) : const Color(0xFFFFFBEB),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _MiniStagePill(
            label: '🟢 Has $has',
            color: const Color(0xFF10B981),
            bg: isDark ? const Color(0xFF1A3329) : const Color(0xFFECFDF5),
          ),
        ),
        if (streak > 0) ...[
          const SizedBox(width: 6),
          _MiniStagePill(
            label: '🔥 $streak',
            color: const Color(0xFFF59E0B),
            bg: isDark ? const Color(0xFF332919) : const Color(0xFFFFF7ED),
          ),
        ],
      ],
    );
  }
}

class _MiniStagePill extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _MiniStagePill({required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}

class _HafizlikActionFooter extends StatelessWidget {
  final HifzDailyQueue? queue;
  final bool isTr;
  final bool hasDue;
  final Color accent;
  final Color alertColor;
  final Color surfaceAlt;
  final Color primaryText;
  final VoidCallback onActionTap;

  const _HafizlikActionFooter({
    required this.queue,
    required this.isTr,
    required this.hasDue,
    required this.accent,
    required this.alertColor,
    required this.surfaceAlt,
    required this.primaryText,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final String title;
    final String btnLabel;
    if (queue == null) {
      title = isTr ? 'Günlük hafızlık dersini başlat' : 'Start daily hifz lesson';
      btnLabel = isTr ? 'Rahleyi Aç' : 'Open';
    } else if (hasDue) {
      final firstDuePage = queue!.hasDuePages.isNotEmpty
          ? queue!.hasDuePages.first.plan.pageId
          : (queue!.pismisPages.isNotEmpty ? queue!.pismisPages.first.plan.pageId : queue!.hamPageId);
      title = isTr ? '⚠️ ${queue!.totalDueCount} Tekrar Vakti · Sayfa $firstDuePage' : '⚠️ ${queue!.totalDueCount} Due · Page $firstDuePage';
      btnLabel = isTr ? 'Tekrar Et' : 'Review';
    } else {
      title = isTr ? '📖 Yeni Ders: Sayfa ${queue!.hamPageId} (${queue!.hamSurahName})' : '📖 Lesson: Page ${queue!.hamPageId} (${queue!.hamSurahName})';
      btnLabel = isTr ? 'Derse Başla' : 'Practice';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: surfaceAlt, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: hasDue ? alertColor : primaryText),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: onActionTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: hasDue ? alertColor : accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              minimumSize: Size.zero,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(btnLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
