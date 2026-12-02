import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/release_notes_catalog.dart';

Future<void> showReleaseNotesSheet(
  BuildContext context, {
  bool showHistory = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReleaseNotesSheet(initialShowHistory: showHistory),
  );
}

class _ReleaseNotesSheet extends StatefulWidget {
  const _ReleaseNotesSheet({required this.initialShowHistory});

  final bool initialShowHistory;

  @override
  State<_ReleaseNotesSheet> createState() => _ReleaseNotesSheetState();
}

class _ReleaseNotesSheetState extends State<_ReleaseNotesSheet> {
  late bool _showHistory;

  @override
  void initState() {
    super.initState();
    _showHistory = widget.initialShowHistory;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final latest = ReleaseNotesCatalog.latest;
    final history = ReleaseNotesCatalog.entries.skip(1).toList(growable: false);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.84,
        ),
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + bottomInset * 0.25),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: palette.inkOutline, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: palette.inkOutline.withValues(alpha: 0.28),
              offset: const Offset(0, 6),
              blurRadius: 18,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: palette.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.accent, width: 1.2),
                  ),
                  child: Text(
                    'v${latest.version} • Yenilikler',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: palette.accent,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  latest.dateLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(latest.headline, style: theme.textTheme.titleLarge),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in latest.highlights)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _HighlightCard(item: item, palette: palette),
                      ),
                    if (history.isNotEmpty) ...[
                      InkWell(
                        onTap: () =>
                            setState(() => _showHistory = !_showHistory),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 18,
                                color: palette.inkMuted,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Önceki Sürümler',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: palette.ink,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                _showHistory
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                color: palette.inkMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showHistory)
                        for (final past in history)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 8),
                            child: _PastReleaseCard(
                              entry: past,
                              palette: palette,
                            ),
                          ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TactileGameButton(
              key: const Key('release_notes_close_button'),
              expanded: true,
              color: palette.accent,
              icon: Icons.explore_rounded,
              label: 'Keşfet',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.item, required this.palette});

  final ReleaseNoteHighlight item;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return GameTactileCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 16,
      elevationDepth: 2,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: palette.arenaGold.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.inkOutline, width: 1.2),
            ),
            child: Icon(item.icon, size: 20, color: palette.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.detail,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PastReleaseCard extends StatelessWidget {
  const _PastReleaseCard({required this.entry, required this.palette});

  final ReleaseNoteEntry entry;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'v${entry.version}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: palette.accent,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                entry.dateLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            entry.headline,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: palette.ink,
            ),
          ),
          const SizedBox(height: 4),
          for (final h in entry.highlights)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '• ${h.title}: ${h.detail}',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: palette.inkMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
