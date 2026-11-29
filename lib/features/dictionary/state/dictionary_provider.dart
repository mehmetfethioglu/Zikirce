import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/utils/turkish_text.dart';
import '../../../data/models/dictionary_entry.dart';
import '../../progress/state/progress_controller.dart';

enum DictionaryFilter { all, discovered, mastered, saved }

final dictionaryFilterProvider =
    StateProvider<DictionaryFilter>((ref) => DictionaryFilter.all);

final dictionaryQueryProvider = StateProvider<String>((ref) => '');

final dictionaryEntriesProvider = Provider<List<DictionaryEntry>>((ref) {
  final bootstrap = ref.watch(bootstrapProvider);
  if (bootstrap.isLoading || bootstrap.hasError) return const [];

  final repo = ref.watch(dictionaryRepositoryProvider);
  final filter = ref.watch(dictionaryFilterProvider);
  final query = TurkishText.normalize(ref.watch(dictionaryQueryProvider));
  final progress =
      ref.watch(progressControllerProvider.select((s) => s.progress));

  if (filter == DictionaryFilter.all) {
    return query.isEmpty ? repo.getAll(limit: 180) : repo.search(query, limit: 150);
  }

  final Iterable<String> targetKeys = switch (filter) {
    DictionaryFilter.discovered => progress.discoveredWords,
    DictionaryFilter.mastered => progress.wordMastery.entries
        .where((e) => e.value >= 3)
        .map((e) => e.key),
    DictionaryFilter.saved => progress.savedWords,
    DictionaryFilter.all => const <String>[],
  };

  final results = <DictionaryEntry>[];
  for (final key in targetKeys) {
    final entry = repo.lookup(key);
    if (entry == null) continue;
    if (query.isEmpty ||
        entry.key.contains(query) ||
        TurkishText.normalize(entry.clue).contains(query)) {
      results.add(entry);
    }
  }
  results.sort((a, b) => a.key.compareTo(b.key));
  return List<DictionaryEntry>.unmodifiable(results);
});
