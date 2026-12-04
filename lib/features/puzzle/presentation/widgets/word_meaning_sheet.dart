import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/dictionary_entry.dart';

class WordMeaningSheet extends StatelessWidget {
  const WordMeaningSheet({
    super.key,
    required this.wordDisplay,
    required this.wordKey,
    required this.clue,
    required this.meaning,
    required this.isSaved,
    this.masteryLevel = 0,
    this.relatedEntries = const [],
    this.exampleQuotes = const [],
    this.onSpeakWord,
    required this.onToggleSave,
    this.onSelectRelated,
  });

  final String wordDisplay;
  final String wordKey;
  final String clue;
  final String meaning;
  final bool isSaved;
  final int masteryLevel;
  final List<DictionaryEntry> relatedEntries;
  final List<({String source, String sentence})> exampleQuotes;
  final VoidCallback? onSpeakWord;
  final VoidCallback onToggleSave;
  final void Function(DictionaryEntry entry)? onSelectRelated;

  static Future<void> showFromEntry(
    BuildContext context, {
    required DictionaryEntry entry,
    required bool isSaved,
    int masteryLevel = 0,
    List<DictionaryEntry> relatedEntries = const [],
    List<({String source, String sentence})> exampleQuotes = const [],
    VoidCallback? onSpeakWord,
    required VoidCallback onToggleSave,
    void Function(DictionaryEntry entry)? onSelectRelated,
  }) {
    return showModernPopup<void>(
      context: context,
      builder: (_) => _MeaningSheetWrapper(
        wordDisplay: entry.display,
        wordKey: entry.key,
        clue: entry.clue,
        meaning: entry.meaning,
        initialSaved: isSaved,
        masteryLevel: masteryLevel,
        relatedEntries: relatedEntries,
        exampleQuotes: exampleQuotes,
        onSpeakWord: onSpeakWord,
        onToggleSave: onToggleSave,
        onSelectRelated: onSelectRelated,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final masteryLabel = switch (masteryLevel) {
      >= 3 => '● Özümsendi',
      2 => '◐ Pekişiyor',
      1 => '○ Keşfedildi',
      _ => null,
    };

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.border, width: 1.4),
      ),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(wordDisplay, style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${wordKey.length} harf',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.inkMuted,
                              ),
                            ),
                          ),
                          if (masteryLabel != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: masteryLevel >= 3
                                    ? palette.accentSoft
                                    : palette.warmSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                masteryLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: masteryLevel >= 3
                                      ? palette.accent
                                      : palette.warm,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (onSpeakWord != null) ...[
                  Semantics(
                    button: true,
                    label: '$wordDisplay telaffuzunu dinle',
                    child: IconButton.filledTonal(
                      tooltip: 'Telaffuzu dinle',
                      onPressed: onSpeakWord,
                      style: IconButton.styleFrom(
                        backgroundColor: palette.accentSoft,
                        foregroundColor: palette.accent,
                      ),
                      icon: const Icon(Icons.volume_up_rounded),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                IconButton.filledTonal(
                  tooltip: isSaved ? 'Kayıttan çıkar' : 'Kaydet',
                  onPressed: onToggleSave,
                  style: IconButton.styleFrom(
                    backgroundColor:
                        isSaved ? palette.accentSoft : palette.surfaceMuted,
                    foregroundColor:
                        isSaved ? palette.accent : palette.inkMuted,
                  ),
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Divider(color: palette.border),
            const SizedBox(height: 16),
            Text(
              'KISA ANLAM',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: palette.inkMuted,
              ),
            ),
            const SizedBox(height: 6),
            Text(clue, style: theme.textTheme.bodyLarge),
            if (meaning.isNotEmpty && meaning != clue) ...[
              const SizedBox(height: 16),
              Text(
                'AÇIKLAMA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: palette.inkMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                meaning,
                style: theme.textTheme.bodyMedium?.copyWith(color: palette.ink),
              ),
            ],
            if (exampleQuotes.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'KÜLLİYATTA GEÇTİĞİ VECİZELER',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: palette.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              for (final q in exampleQuotes) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.sentence,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.ink,
                          height: 1.38,
                        ),
                      ),
                      if (q.source.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          q.source,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: palette.accent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
            if (relatedEntries.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'İLİŞKİLİ KAVRAMLAR',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: palette.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final rel in relatedEntries)
                    ActionChip(
                      label: Text(rel.display),
                      backgroundColor: palette.canvas,
                      side: BorderSide(color: palette.border),
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.ink,
                      ),
                      onPressed: onSelectRelated == null
                          ? null
                          : () => onSelectRelated!(rel),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MeaningSheetWrapper extends StatefulWidget {
  const _MeaningSheetWrapper({
    required this.wordDisplay,
    required this.wordKey,
    required this.clue,
    required this.meaning,
    required this.initialSaved,
    required this.masteryLevel,
    required this.relatedEntries,
    required this.exampleQuotes,
    this.onSpeakWord,
    required this.onToggleSave,
    this.onSelectRelated,
  });

  final String wordDisplay;
  final String wordKey;
  final String clue;
  final String meaning;
  final bool initialSaved;
  final int masteryLevel;
  final List<DictionaryEntry> relatedEntries;
  final List<({String source, String sentence})> exampleQuotes;
  final VoidCallback? onSpeakWord;
  final VoidCallback onToggleSave;
  final void Function(DictionaryEntry entry)? onSelectRelated;

  @override
  State<_MeaningSheetWrapper> createState() => _MeaningSheetWrapperState();
}

class _MeaningSheetWrapperState extends State<_MeaningSheetWrapper> {
  late bool _saved = widget.initialSaved;

  @override
  Widget build(BuildContext context) {
    return WordMeaningSheet(
      wordDisplay: widget.wordDisplay,
      wordKey: widget.wordKey,
      clue: widget.clue,
      meaning: widget.meaning,
      isSaved: _saved,
      masteryLevel: widget.masteryLevel,
      relatedEntries: widget.relatedEntries,
      exampleQuotes: widget.exampleQuotes,
      onSpeakWord: widget.onSpeakWord,
      onToggleSave: () {
        setState(() => _saved = !_saved);
        widget.onToggleSave();
      },
      onSelectRelated: widget.onSelectRelated,
    );
  }
}
