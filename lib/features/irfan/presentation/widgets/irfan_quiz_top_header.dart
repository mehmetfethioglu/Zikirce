import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../domain/irfan_models.dart';
import '../../providers/irfan_providers.dart';
import 'irfan_quiz_joker_and_advance.dart';

class IrfanQuizTopHeader extends ConsumerWidget {
  final VoidCallback onClose;

  const IrfanQuizTopHeader({super.key, required this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final mode = ref.watch(irfanQuizNotifierProvider.select((s) => s.mode));
    final topic =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.activeTopic));
    final currentIndex =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.currentIndex));
    final total =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.questions.length));
    final progress =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.progress));
    final isAnswered =
        ref.watch(irfanQuizNotifierProvider.select((s) => s.isAnswered));
    final gold = ref.watch(goldCountProvider.select((v) => v.valueOrNull ?? 0));
    final diamonds =
        ref.watch(diamondCountProvider.select((v) => v.valueOrNull ?? 0));

    final title = topic != null ? topic.label(isTr) : mode.label(isTr);
    final subtitle = isAnswered
        ? (isTr
            ? 'Soru ${currentIndex + 1} / $total • ⏸ Hikmet Okuması'
            : 'Question ${currentIndex + 1} / $total • ⏸ Paused')
        : (isTr
            ? 'Soru ${currentIndex + 1} / $total'
            : 'Question ${currentIndex + 1} / $total');

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onClose,
                icon: Icon(Icons.close_rounded, color: colors.primaryText),
                tooltip: isTr ? 'Kapat' : 'Close',
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const _QuizHourglassPill(),
              const SizedBox(width: 6),
              _HeaderBalanceBadge(gold: gold, diamonds: diamonds),
            ],
          ),
          const SizedBox(height: 6),
          _QuizProgressBar(progress: progress),
        ],
      ),
    );
  }
}

class _HeaderBalanceBadge extends StatelessWidget {
  final int gold;
  final int diamonds;

  const _HeaderBalanceBadge({required this.gold, required this.diamonds});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '🪙 $gold',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '💎 $diamonds',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizProgressBar extends StatelessWidget {
  final double progress;

  const _QuizProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: progress),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return LinearProgressIndicator(
              value: value,
              minHeight: 6,
              backgroundColor: colors.borderStroke,
              valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
            );
          },
        ),
      ),
    );
  }
}

class _QuizHourglassPill extends ConsumerWidget {
  const _QuizHourglassPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final remainingSeconds = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.remainingSeconds),
    );
    final formatted = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.formattedRemainingTime),
    );
    final isAnswered = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.isAnswered),
    );
    final isFinished = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.isFinished),
    );

    final isCritical = !isAnswered && remainingSeconds <= 10;
    final isWarning = !isAnswered && remainingSeconds <= 25;
    final tint = isAnswered
        ? colors.secondaryTextAlt
        : isCritical
            ? const Color(0xFFDC2626)
            : isWarning
                ? const Color(0xFFD97706)
                : colors.accent;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isFinished ? null : () => _openTimeExtensionSheet(context, ref),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tint.withValues(alpha: 0.45)),
          ),
          child: Text(
            '${isAnswered ? '⏸' : '⏳'} $formatted',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: tint,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openTimeExtensionSheet(BuildContext context, WidgetRef ref) async {
  HapticService.selectionClick();
  final isTr = context.l10n.isTurkish;
  final gold = ref.read(goldCountProvider).valueOrNull ?? 0;
  final diamonds = ref.read(diamondCountProvider).valueOrNull ?? 0;

  final choice = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => IrfanQuizJokerCurrencySheet(
      title: isTr
          ? '+${IrfanEconomyConfig.timeExtensionSeconds} sn Süre Uzatma'
          : '+${IrfanEconomyConfig.timeExtensionSeconds}s Time Extension',
      goldCost: IrfanEconomyConfig.timeExtensionGoldCost,
      diamondCost: IrfanEconomyConfig.timeExtensionDiamondCost,
      currentGold: gold,
      currentDiamonds: diamonds,
    ),
  );

  if (choice == null || !context.mounted) return;
  final ok = await ref
      .read(irfanQuizNotifierProvider.notifier)
      .extendSessionTime(useDiamonds: choice);
  if (!context.mounted) return;
  if (ok) {
    HapticService.lightImpact();
  } else {
    showIrfanInsufficientBalanceNotice(context, isTr);
  }
}
