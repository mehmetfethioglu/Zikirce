import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/irfan_models.dart';
import 'irfan_hikmet_action_buttons.dart';

const Color _emeraldSuccess = Color(0xFF10B981);
const Color _seljukGold = Color(0xFFD4A574);

/// Cevap sonrası zarif "Hikmet & Sahih Kaynak Kartı".
class IrfanHikmetCardView extends StatelessWidget {
  final IrfanHikmetCard hikmet;
  final bool isCorrect;
  final ValueChanged<String>? onPracticeZikir;
  final ValueChanged<int>? onReadFarz;
  final ValueChanged<String>? onReadBook;
  final String? linkedBookTitle;
  final VoidCallback? onUseMistakeShield;
  final bool isShieldUsed;

  const IrfanHikmetCardView({
    super.key,
    required this.hikmet,
    required this.isCorrect,
    this.onPracticeZikir,
    this.onReadFarz,
    this.onReadBook,
    this.linkedBookTitle,
    this.onUseMistakeShield,
    this.isShieldUsed = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isTr = l10n.isTurkish;
    final hanafi = hikmet.hanafiNote?.resolve(isTr);
    final shafii = hikmet.shafiiNote?.resolve(isTr);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isCorrect
              ? _emeraldSuccess.withValues(alpha: 0.45)
              : _seljukGold.withValues(alpha: 0.55),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IrfanHikmetHeaderRow(isCorrect: isCorrect, isShieldUsed: isShieldUsed),
          const SizedBox(height: 12),
          Text(
            hikmet.explanation.resolve(isTr),
            style: TextStyle(fontSize: 14, height: 1.52, color: colors.primaryText),
          ),
          if ((hanafi != null && hanafi.isNotEmpty) ||
              (shafii != null && shafii.isNotEmpty)) ...[
            const SizedBox(height: 14),
            IrfanHikmetFiqhNoteBox(hanafi: hanafi, shafii: shafii),
          ],
          const SizedBox(height: 12),
          IrfanHikmetSourceBadge(sourceRef: hikmet.sourceRef.resolve(isTr)),
          if (onPracticeZikir != null &&
              hikmet.linkedZikirKey != null &&
              hikmet.linkedZikirKey!.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            IrfanPracticeZikirButton(
              label: '${l10n.irfanPracticeZikirCta} • ${hikmet.linkedZikirKey}',
              onTap: () => onPracticeZikir!(hikmet.linkedZikirKey!),
            ),
          ],
          if (!isCorrect)
            _WrongAnswerActionsColumn(
              hikmet: hikmet,
              isTr: isTr,
              linkedBookTitle: linkedBookTitle,
              onUseMistakeShield: onUseMistakeShield,
              onReadFarz: onReadFarz,
              onReadBook: onReadBook,
            ),
        ],
      ),
    );
  }
}

class _WrongAnswerActionsColumn extends StatelessWidget {
  final IrfanHikmetCard hikmet;
  final bool isTr;
  final String? linkedBookTitle;
  final VoidCallback? onUseMistakeShield;
  final ValueChanged<int>? onReadFarz;
  final ValueChanged<String>? onReadBook;

  const _WrongAnswerActionsColumn({
    required this.hikmet,
    required this.isTr,
    required this.linkedBookTitle,
    required this.onUseMistakeShield,
    required this.onReadFarz,
    required this.onReadBook,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (onUseMistakeShield != null) ...[
          const SizedBox(height: 12),
          IrfanMistakeShieldCtaButton(
            label: isTr
                ? '🛡️ İrfan Kalkanı ile Telafi Et (${IrfanEconomyConfig.swapOrShieldDiamondCost} 💎)'
                : '🛡️ Redeem with Wisdom Shield (${IrfanEconomyConfig.swapOrShieldDiamondCost} 💎)',
            onTap: onUseMistakeShield!,
          ),
        ],
        if (hikmet.linkedFarzId != null && onReadFarz != null) ...[
          const SizedBox(height: 10),
          IrfanWrongAnswerStudyButton(
            icon: Icons.menu_book_rounded,
            label: isTr
                ? 'Farz #${hikmet.linkedFarzId} İlmihal Maddesini Oku'
                : 'Read Farz #${hikmet.linkedFarzId} Catechism Entry',
            onTap: () => onReadFarz!(hikmet.linkedFarzId!),
          ),
        ],
        if (hikmet.linkedBookId != null && onReadBook != null) ...[
          const SizedBox(height: 8),
          IrfanWrongAnswerStudyButton(
            icon: Icons.auto_stories_rounded,
            label: isTr
                ? (linkedBookTitle != null
                    ? 'Külliyat\'ta Oku: $linkedBookTitle'
                    : 'Külliyat\'tan İlgili Eseri Oku')
                : (linkedBookTitle != null
                    ? 'Read in Library: $linkedBookTitle'
                    : 'Read Related Book in Library'),
            onTap: () => onReadBook!(hikmet.linkedBookId!),
          ),
        ],
      ],
    );
  }
}
