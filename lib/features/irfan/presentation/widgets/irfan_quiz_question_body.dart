import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../../kuran/data/islamic_bookshelf_models.dart';
import '../../domain/irfan_models.dart';
import '../../providers/irfan_providers.dart';
import 'irfan_question_views.dart';
import 'irfan_quiz_joker_and_advance.dart';
import 'irfan_quiz_joker_toolbar.dart';

class IrfanQuizActiveQuestionBody extends ConsumerWidget {
  final ScrollController scrollController;

  const IrfanQuizActiveQuestionBody({
    super.key,
    required this.scrollController,
  });

  static final Map<String, String> _bookShortTitles = {
    for (final b in IslamicBookshelfCatalog.defaultBooks()) b.id: b.shortTitle,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final question = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.currentQuestion),
    );
    if (question == null) return const SizedBox.shrink();

    final isAnswered =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.isAnswered));
    final isCurrentCorrect =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.isCurrentCorrect));
    final selectedChoiceIndex = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.selectedChoiceIndex),
    );
    final selectedBoolAnswer = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.selectedBoolAnswer),
    );
    final eliminatedIndices = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.eliminatedOptionIndices),
    );
    final isHintRevealed =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.isHintRevealed));
    final isQuestionSwapped = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.isQuestionSwapped),
    );
    final isShieldUsedOnCurrent = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.isShieldUsedOnCurrent),
    );
    final notifier = ref.read(irfanQuizNotifierProvider.notifier);
    final isTr = context.l10n.isTurkish;

    return ListView(
      controller: scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _QuestionStemCard(question: question, isTr: isTr),
        const SizedBox(height: 12),
        if (!isAnswered) ...[
          IrfanQuizJokerToolbar(
            canUseFiftyFifty: question.payload is MultipleChoicePayload &&
                eliminatedIndices.isEmpty,
            canUseHint: !isHintRevealed,
            canUseSwap: !isQuestionSwapped,
          ),
          const SizedBox(height: 12),
        ],
        if (isHintRevealed) ...[
          _RevealedHintBanner(hintText: question.hint.resolve(isTr)),
          const SizedBox(height: 12),
        ],
        _QuestionInteractionSwitch(
          question: question,
          eliminatedIndices: eliminatedIndices,
          isAnswered: isAnswered,
          selectedChoiceIndex: selectedChoiceIndex,
          selectedBoolAnswer: selectedBoolAnswer,
          notifier: notifier,
        ),
        if (isAnswered) ...[
          const SizedBox(height: 18),
          IrfanHikmetCardView(
            hikmet: question.hikmet,
            isCorrect: isCurrentCorrect ?? false,
            onPracticeZikir: null,
            onReadFarz: (farzId) => context.push('/fiqh?farzId=$farzId'),
            onReadBook: (bookId) => context.push('/kulliyat?bookId=$bookId'),
            linkedBookTitle: question.hikmet.linkedBookId != null
                ? _bookShortTitles[question.hikmet.linkedBookId!]
                : null,
            isShieldUsed: isShieldUsedOnCurrent,
            onUseMistakeShield: (!isShieldUsedOnCurrent && isCurrentCorrect == false)
                ? () async {
                    final ok = await notifier.useMistakeShield();
                    if (!context.mounted) return;
                    if (!ok) showIrfanInsufficientBalanceNotice(context, isTr);
                  }
                : null,
          ),
        ],
      ],
    );
  }
}

class _QuestionStemCard extends StatelessWidget {
  final IrfanQuestion question;
  final bool isTr;

  const _QuestionStemCard({required this.question, required this.isTr});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final madhhabBadge = question.madhhabScope.badgeLabel(isTr);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _QuestionMetaChip(
                label: '${question.topic.emoji} ${question.topic.label(isTr)}',
                color: colors.accent,
              ),
              _QuestionMetaChip(
                label: question.tier.label(isTr),
                color: colors.secondaryText,
              ),
              if (madhhabBadge != null)
                _QuestionMetaChip(
                  label: madhhabBadge,
                  color: const Color(0xFF9C6B30),
                ),
            ],
          ),
          const SizedBox(height: 14),
          MixedQuranArabicText(
            text: question.stem.resolve(isTr),
            style: TextStyle(
              fontSize: 16.5,
              height: 1.46,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionInteractionSwitch extends StatelessWidget {
  final IrfanQuestion question;
  final Set<int> eliminatedIndices;
  final bool isAnswered;
  final int? selectedChoiceIndex;
  final bool? selectedBoolAnswer;
  final IrfanQuizNotifier notifier;

  const _QuestionInteractionSwitch({
    required this.question,
    required this.eliminatedIndices,
    required this.isAnswered,
    required this.selectedChoiceIndex,
    required this.selectedBoolAnswer,
    required this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    return switch (question.payload) {
      final MultipleChoicePayload mc => IrfanMultipleChoiceView(
          payload: mc,
          eliminatedOptionIndices: eliminatedIndices,
          isAnswered: isAnswered,
          selectedChoiceIndex: selectedChoiceIndex,
          onSelectOption: (idx) {
            HapticService.selectionClick();
            notifier.submitChoice(idx);
          },
        ),
      final TrueFalsePayload tf => IrfanTrueFalseView(
          payload: tf,
          isAnswered: isAnswered,
          selectedBoolAnswer: selectedBoolAnswer,
          onSelectAnswer: (val) {
            HapticService.selectionClick();
            notifier.submitTrueFalse(val);
          },
        ),
      final MatchingPayload mp => IrfanMatchingView(
          questionId: question.id,
          payload: mp,
          isAnswered: isAnswered,
          onCompleted: (mistakes) {
            notifier.submitMatching(mistakesCount: mistakes);
          },
        ),
    };
  }
}

class _QuestionMetaChip extends StatelessWidget {
  final String label;
  final Color color;

  const _QuestionMetaChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class _RevealedHintBanner extends StatelessWidget {
  final String hintText;

  const _RevealedHintBanner({required this.hintText});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const gold = Color(0xFFD4A574);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('💡', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hintText,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: colors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
