import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../state/daily_quest_model.dart';

class DailyQuestsSheet extends StatelessWidget {
  const DailyQuestsSheet({
    super.key,
    required this.quests,
  });

  final List<DailyQuestItem> quests;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: palette.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Günün Mikro-Görevleri', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Küçük adımlarla ödülleri topla, kelime dağarcığını derinleştir.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < quests.length; i++) ...[
            _QuestTile(quest: quests[i], palette: palette),
            if (i < quests.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _QuestTile extends StatelessWidget {
  const _QuestTile({
    required this.quest,
    required this.palette,
  });

  final DailyQuestItem quest;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = quest.isCompleted;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: done ? palette.accentSoft.withValues(alpha: 0.65) : palette.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done ? palette.accent.withValues(alpha: 0.4) : palette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: done ? palette.accent : palette.inkMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(quest.title, style: theme.textTheme.titleMedium),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: done ? palette.accentSoft : palette.warmSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  done ? 'Tamam' : '+${quest.rewardCoins}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: done ? palette.accent : palette.warm,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: quest.ratio,
                    minHeight: 6,
                    backgroundColor: palette.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${quest.progress}/${quest.target}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
