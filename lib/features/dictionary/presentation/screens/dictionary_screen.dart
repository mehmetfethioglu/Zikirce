import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/voice_narration_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/dictionary_entry.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/widgets/word_meaning_sheet.dart';
import '../../state/dictionary_provider.dart';
import '../widgets/dictionary_entry_tile.dart';
import '../widgets/dictionary_filter_bar.dart';

class DictionaryScreen extends ConsumerStatefulWidget {
  const DictionaryScreen({super.key});

  @override
  ConsumerState<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends ConsumerState<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      ref.read(dictionaryQueryProvider.notifier).state = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final bootstrap = ref.watch(bootstrapProvider);
    final dictRepo = ref.watch(dictionaryRepositoryProvider);
    final controller = ref.read(progressControllerProvider.notifier);
    final filter = ref.watch(dictionaryFilterProvider);
    final entries = ref.watch(dictionaryEntriesProvider);
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final isPlusActive = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final srsRepo = ref.watch(srsRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kelime Sandığım')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dictRepo.totalCount > 0
                        ? '${dictRepo.totalCount} kelime • ${progress.masteredWordCount} özümsendi'
                        : 'Sözlük hazırlanıyor...',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (progress.discoveredWords.length >= 3) ...[
                    const SizedBox(height: 10),
                    QuickReviewBanner(
                      progress: progress,
                      dictRepo: dictRepo,
                      controller: controller,
                      srsRepository: srsRepo,
                      isPlusActive: isPlusActive,
                    ),
                  ],
                  const SizedBox(height: 10),
                  _SearchInputField(
                    searchController: _searchController,
                    hasQuery: ref.watch(dictionaryQueryProvider).isNotEmpty,
                    onChanged: _onSearchChanged,
                    onClear: () {
                      _debounceTimer?.cancel();
                      _searchController.clear();
                      ref.read(dictionaryQueryProvider.notifier).state = '';
                    },
                  ),
                  const SizedBox(height: 10),
                  DictionaryFilterRow(
                    filter: filter,
                    progress: progress,
                    onSelect: (f) =>
                        ref.read(dictionaryFilterProvider.notifier).state = f,
                  ),
                ],
              ),
            ),
            Divider(color: palette.border),
            Expanded(
              child: bootstrap.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: Text(
                    'Sözlük yüklenemedi.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                data: (_) => entries.isEmpty
                    ? Center(
                        child: Text(
                          filter == DictionaryFilter.all
                              ? 'Aramanızla eşleşen kelime bulunamadı.'
                              : 'Bu listede henüz kelime yok.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    : ListView.separated(
                        itemCount: entries.length,
                        separatorBuilder: (_, _) => Divider(
                          color: palette.border,
                          indent: 16,
                          endIndent: 16,
                        ),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          return DictionaryEntryTile(
                            entry: entry,
                            isSaved: progress.savedWords.contains(entry.key),
                            masteryLevel: progress.masteryOf(entry.key),
                            onToggleSave: () => controller.toggleSavedWord(entry.key),
                            onTap: () => _openEntrySheet(context, entry),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEntrySheet(BuildContext context, DictionaryEntry entry) {
    final dictRepo = ref.read(dictionaryRepositoryProvider);
    final levelRepo = ref.read(levelRepositoryProvider);
    final progress = ref.read(progressControllerProvider).progress;
    final related = dictRepo.findRelated(entry, limit: 4);
    final examples = <({String source, String sentence})>[];
    final seenSentences = <String>{};
    for (final lvl in levelRepo.levels) {
      if (lvl.words.any((w) => w.word == entry.key)) {
        final sentence = lvl.renderFullSentence();
        if (seenSentences.add(sentence)) {
          examples.add((source: lvl.source, sentence: sentence));
          if (examples.length >= 3) break;
        }
      }
    }

    WordMeaningSheet.showFromEntry(
      context,
      entry: entry,
      isSaved: progress.savedWords.contains(entry.key),
      masteryLevel: progress.masteryOf(entry.key),
      relatedEntries: related,
      exampleQuotes: examples,
      onSpeakWord: () => unawaited(
        ref.read(voiceNarrationServiceProvider).playClip(
              entry.key,
              VoiceClipKind.word,
            ),
      ),
      onToggleSave: () =>
          ref.read(progressControllerProvider.notifier).toggleSavedWord(entry.key),
      onSelectRelated: (rel) {
        Navigator.of(context).pop();
        _openEntrySheet(context, rel);
      },
    );
  }
}

class _SearchInputField extends StatelessWidget {
  const _SearchInputField({
    required this.searchController,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController searchController;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return TextField(
      controller: searchController,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Kelime veya anlam ara...',
        prefixIcon: Icon(Icons.search_rounded, color: palette.inkMuted),
        suffixIcon: !hasQuery
            ? null
            : IconButton(
                tooltip: 'Temizle',
                onPressed: onClear,
                icon: Icon(Icons.close_rounded, color: palette.inkMuted),
              ),
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
      ),
    );
  }
}
