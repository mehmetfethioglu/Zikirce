import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/irfan_providers.dart';
import 'irfan_quiz_celebration_sections.dart';
import 'irfan_session_zikir_prompt_card.dart';
import 'irfan_share_preview_modal.dart';

class IrfanQuizCelebrationView extends ConsumerWidget {
  final VoidCallback onReturnToHub;

  const IrfanQuizCelebrationView({super.key, required this.onReturnToHub});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTr = context.l10n.isTurkish;
    final mode = ref.watch(irfanQuizNotifierProvider.select((s) => s.mode));
    final topic =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.activeTopic));
    final correctCount =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.correctCount));
    final questions =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.questions));
    final earnedGold =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.earnedGold));
    final earnedDiamonds =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.earnedDiamonds));
    final spentGold =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.spentGold));
    final spentDiamonds =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.spentDiamonds));
    final streakDays = ref.watch(
      irfanDashboardProvider.select((v) => v.valueOrNull?.irfanStreakDays ?? 0),
    );
    final sessionZikirs = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.sessionLinkedZikirs),
    );

    final sessionTitle = topic != null ? topic.label(isTr) : mode.label(isTr);
    final featured = questions.firstOrNull;
    final featuredQuote = featured != null
        ? featured.hikmet.explanation.resolve(isTr)
        : (isTr
            ? 'İlim öğrenmek her Müslüman üzerine farzdır.'
            : 'Seeking knowledge is an obligation upon every Muslim.');
    final featuredSource = featured != null
        ? featured.hikmet.sourceRef.resolve(isTr)
        : (isTr ? 'İbn Mâce, Mukaddime, 17' : 'Ibn Majah, Muqaddimah, 17');

    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CelebrationHeroHeader(sessionTitle: sessionTitle, isTr: isTr),
            const SizedBox(height: 20),
            _CelebrationRewardWrap(
              correctCount: correctCount,
              totalCount: questions.length,
              earnedGold: earnedGold,
              earnedDiamonds: earnedDiamonds,
              spentGold: spentGold,
              spentDiamonds: spentDiamonds,
              isTr: isTr,
            ),
            const SizedBox(height: 22),
            _CelebrationQuoteCard(quote: featuredQuote, source: featuredSource),
            if (sessionZikirs.isNotEmpty) ...[
              const SizedBox(height: 18),
              IrfanSessionZikirPromptCard(zikirKeys: sessionZikirs),
            ],
            const SizedBox(height: 24),
            CelebrationActionButtons(
              isTr: isTr,
              onShare: () {
                HapticService.selectionClick();
                IrfanSharePreviewModal.show(
                  context: context,
                  sessionTitle: sessionTitle,
                  correctCount: correctCount,
                  totalQuestions: questions.length,
                  streakDays: streakDays,
                  hikmetQuote: featuredQuote,
                  sourceRef: featuredSource,
                );
              },
              onReturnToHub: onReturnToHub,
            ),
          ],
        ),
      ),
    );
  }
}

class _CelebrationRewardWrap extends StatelessWidget {
  final int correctCount;
  final int totalCount;
  final int earnedGold;
  final int earnedDiamonds;
  final int spentGold;
  final int spentDiamonds;
  final bool isTr;

  const _CelebrationRewardWrap({
    required this.correctCount,
    required this.totalCount,
    required this.earnedGold,
    required this.earnedDiamonds,
    required this.spentGold,
    required this.spentDiamonds,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        RewardSummaryChip(
          emoji: '🎯',
          label: isTr
              ? '$correctCount / $totalCount Doğru'
              : '$correctCount / $totalCount Correct',
        ),
        if (earnedGold > 0)
          RewardSummaryChip(
            emoji: '🪙',
            label: '+$earnedGold ${isTr ? 'Altın' : 'Gold'}',
          ),
        if (earnedDiamonds > 0)
          RewardSummaryChip(
            emoji: '💎',
            label: '+$earnedDiamonds ${isTr ? 'Elmas' : 'Diamond'}',
          ),
        if (spentGold > 0)
          RewardSummaryChip(
            emoji: '🪙',
            label: '-$spentGold ${isTr ? 'Harcandı' : 'Spent'}',
          ),
        if (spentDiamonds > 0)
          RewardSummaryChip(
            emoji: '💎',
            label: '-$spentDiamonds ${isTr ? 'Harcandı' : 'Spent'}',
          ),
      ],
    );
  }
}

class _CelebrationQuoteCard extends StatelessWidget {
  final String quote;
  final String source;

  const _CelebrationQuoteCard({required this.quote, required this.source});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        children: [
          Text(
            '“$quote”',
            textAlign: TextAlign.center,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.48,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            source,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: colors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
