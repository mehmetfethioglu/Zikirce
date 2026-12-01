import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/router/app_deep_link_router.dart';
import '../../features/gamification/providers/gamification_providers.dart';
import '../../features/namaz_vakitleri/providers/prayer_providers.dart';
import '../localization/app_localizations.dart';
import '../services/haptic_service.dart';
import '../theme/app_theme_colors.dart';
import 'notification_prayer_question_sheet.dart';
import 'notification_sheet_content_resolver.dart';

/// Rich detail modal sheet for notification reminders and summaries.
class NotificationInfoBottomSheet extends ConsumerWidget {
  final NotificationDetailSpec spec;

  const NotificationInfoBottomSheet({super.key, required this.spec});

  void _copyContent(BuildContext context, NotificationSheetContent content) {
    Clipboard.setData(ClipboardData(text: '${content.title}\n\n${content.body}'));
    HapticService.selectionClick();
    final isTr = context.l10n.isTurkish;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isTr ? 'Hatırlatma metni kopyalandı' : 'Reminder text copied'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String? _resolveGoalText(WidgetRef ref, bool isTr) {
    final goalsStatus = (spec.kind == NotificationDetailKind.quranReminder ||
            spec.kind == NotificationDetailKind.zikirReminder)
        ? ref.watch(dailyGoalsStatusProvider.select((a) => a.valueOrNull))
        : null;
    if (spec.kind == NotificationDetailKind.quranReminder && goalsStatus != null) {
      return isTr
          ? 'Bugünkü Hedef: ${goalsStatus.todayKuranPages} / ${goalsStatus.kuranGoal} sayfa'
          : "Today's Goal: ${goalsStatus.todayKuranPages} / ${goalsStatus.kuranGoal} pages";
    }
    if (spec.kind == NotificationDetailKind.zikirReminder && goalsStatus != null) {
      return isTr
          ? 'Bugünkü Hedef: ${goalsStatus.todayZikirCount} / ${goalsStatus.zikirGoal} zikir'
          : "Today's Goal: ${goalsStatus.todayZikirCount} / ${goalsStatus.zikirGoal} dhikr";
    }
    if (spec.kind == NotificationDetailKind.kazaReminder) {
      final rem = ref.watch(kazaSummaryProvider.select((s) => s.totalRemaining));
      return isTr ? 'Toplam Kalan Kaza: $rem vakit' : 'Remaining Kaza: $rem prayers';
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = resolveNotificationSheetContent(spec, isTr);
    final goalText = _resolveGoalText(ref, isTr);

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NotificationSheetHandle(borderColor: colors.borderStroke),
              const SizedBox(height: 12),
              _InfoHeaderRow(
                badge: content.badge,
                allowCopy: content.allowCopy,
                isTr: isTr,
                isDark: isDark,
                colors: colors,
                onCopy: () => _copyContent(context, content),
              ),
              const SizedBox(height: 8),
              _InfoTitleRow(content: content, colors: colors, isDark: isDark),
              const SizedBox(height: 14),
              _InfoBodyAndGoalBox(
                body: content.body,
                goalText: goalText,
                colors: colors,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  content.ctaLabel,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoHeaderRow extends StatelessWidget {
  final String badge;
  final bool allowCopy;
  final bool isTr;
  final bool isDark;
  final AppThemeColors colors;
  final VoidCallback onCopy;

  const _InfoHeaderRow({
    required this.badge,
    required this.allowCopy,
    required this.isTr,
    required this.isDark,
    required this.colors,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            badge,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: colors.accent),
          ),
        ),
        const Spacer(),
        if (allowCopy)
          IconButton(
            icon: Icon(Icons.copy_rounded, color: colors.secondaryText, size: 20),
            onPressed: onCopy,
            tooltip: isTr ? 'Metni Kopyala' : 'Copy Text',
          ),
        IconButton(
          icon: Icon(Icons.close_rounded, color: colors.secondaryText),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _InfoTitleRow extends StatelessWidget {
  final NotificationSheetContent content;
  final AppThemeColors colors;
  final bool isDark;

  const _InfoTitleRow({
    required this.content,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(content.icon, style: const TextStyle(fontSize: 24)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            content.title,
            style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.bold, color: colors.primaryText),
          ),
        ),
      ],
    );
  }
}

class _InfoBodyAndGoalBox extends StatelessWidget {
  final String body;
  final String? goalText;
  final AppThemeColors colors;

  const _InfoBodyAndGoalBox({
    required this.body,
    required this.goalText,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.borderStroke),
          ),
          child: Text(
            body,
            style: TextStyle(fontSize: 14.5, height: 1.5, color: colors.primaryText),
          ),
        ),
        if (goalText != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.accent.withValues(alpha: 0.22)),
            ),
            child: Row(
              children: [
                Icon(Icons.track_changes_rounded, size: 18, color: colors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    goalText!,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.primaryText),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
