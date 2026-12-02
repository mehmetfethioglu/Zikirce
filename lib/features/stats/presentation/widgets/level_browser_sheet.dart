import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/puzzle_level.dart';

class LevelBrowserSheet extends StatelessWidget {
  const LevelBrowserSheet({
    super.key,
    required this.pack,
    required this.packLevels,
    required this.completedLevelIds,
    required this.onSelectLevel,
  });

  final QuotePack pack;
  final List<PuzzleLevel> packLevels;
  final Set<int> completedLevelIds;
  final void Function(int levelId) onSelectLevel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.border, width: 1.4),
      ),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(pack.title, style: theme.textTheme.titleLarge)),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(pack.subtitle, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: packLevels.length,
              itemBuilder: (context, index) {
                final lvl = packLevels[index];
                final completed = completedLevelIds.contains(lvl.id);

                return InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelectLevel(lvl.id);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: completed
                          ? palette.accentSoft
                          : palette.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: completed ? palette.accent : palette.border,
                      ),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: completed ? palette.accent : palette.ink,
                      ),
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
