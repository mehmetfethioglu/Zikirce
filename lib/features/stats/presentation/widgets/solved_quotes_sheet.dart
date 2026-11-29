import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';

class SolvedQuotesSheet extends StatelessWidget {
  const SolvedQuotesSheet({
    super.key,
    required this.solvedLevels,
    this.onOpenShareStudio,
  });

  final List<PuzzleLevel> solvedLevels;
  final void Function(PuzzleLevel level)? onOpenShareStudio;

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
          Text('Çözülen Vecizeler', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Açtığın tüm sözleri yeniden okuyup kart olarak paylaşabilirsin.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (solvedLevels.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Henüz tamamlanmış bir vecize yok.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: solvedLevels.length,
                separatorBuilder: (_, _) => Divider(color: palette.border),
                itemBuilder: (context, index) {
                  final level = solvedLevels[index];
                  return InkWell(
                    onTap: () {
                      if (onOpenShareStudio != null) {
                        onOpenShareStudio!(level);
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                QuoteShareStudioScreen(level: level),
                          ),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '“${level.renderFullSentence()}”',
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontFamily: AppTheme.serifFamily,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  level.author,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.share_outlined,
                            size: 18,
                            color: palette.accent,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
