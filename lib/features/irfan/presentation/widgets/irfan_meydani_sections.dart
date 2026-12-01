import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../namaz_vakitleri/presentation/screens/fiqh_library_screen.dart';
import '../../domain/irfan_models.dart';
import '../../providers/irfan_providers.dart';
import 'irfan_daily_hero_card.dart';
import 'irfan_sm2_review_banner.dart';
import 'irfan_topic_map_grid.dart';

/// Academy tab content displaying Daily 5, SM-2 review, and Topic Mastery grid.
class IrfanAcademySection extends ConsumerWidget {
  final VoidCallback onStartDaily;
  final VoidCallback onStartSm2;
  final void Function(IrfanTopic topic, IrfanTier tier) onSelectTopicTier;
  final VoidCallback onOpenLibraryTab;

  const IrfanAcademySection({
    super.key,
    required this.onStartDaily,
    required this.onStartSm2,
    required this.onSelectTopicTier,
    required this.onOpenLibraryTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(irfanDashboardProvider);
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;

    return summaryAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator(color: colors.accent)),
      ),
      error: (_, __) => IrfanDailyHeroCard(
        isDailyCompleted: false,
        dailyCorrectCount: 0,
        activeThemeLabel: null,
        irfanStreakDays: 0,
        totalSolved: 0,
        onStartDaily: onStartDaily,
      ),
      data: (summary) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IrfanDailyHeroCard(
            isDailyCompleted: summary.isDailyCompleted,
            dailyCorrectCount: summary.dailyCorrectCount,
            activeThemeLabel: summary.activeThemeLabel(isTr),
            irfanStreakDays: summary.irfanStreakDays,
            totalSolved: summary.totalSolved,
            onStartDaily: onStartDaily,
          ),
          const SizedBox(height: 14),
          IrfanSm2ReviewBanner(
            dueSm2Count: summary.dueSm2Count,
            totalSm2PoolCount: summary.totalSm2PoolCount,
            isFreeUsedToday: summary.isSm2FreeUsedToday,
            onStartReview: onStartSm2,
          ),
          const SizedBox(height: 20),
          IrfanTopicMapGrid(
            masteryByNode: summary.masteryByNode,
            onSelectTopicTier: onSelectTopicTier,
            onOpenLibraryTab: onOpenLibraryTab,
          ),
        ],
      ),
    );
  }
}

/// Embedded 32 Farz library tab content with direct topic-quiz launch hooks.
class IrfanLibrarySection extends StatelessWidget {
  final int? initialFarzId;
  final ValueChanged<int> onStartQuizForFarz;

  const IrfanLibrarySection({
    super.key,
    required this.initialFarzId,
    required this.onStartQuizForFarz,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.accent.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, size: 19, color: colors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isTr
                      ? 'Önce Oku, Sonra Kendini Sına: Herhangi bir farz maddesini okuyup anında ilgili sorularla pekiştirebilirsiniz.'
                      : 'Read First, Then Test Yourself: Study any of the 32 Farz entries and launch a targeted quiz right away.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.38,
                    fontWeight: FontWeight.w500,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FiqhLibraryView(
          isEmbedded: true,
          initialFarzId: initialFarzId,
          onStartQuizForFarz: onStartQuizForFarz,
        ),
      ],
    );
  }
}
