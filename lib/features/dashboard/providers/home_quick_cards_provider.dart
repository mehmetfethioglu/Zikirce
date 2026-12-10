import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/session/session_providers.dart';
import '../data/home_quick_cards_repository.dart';
import '../domain/home_quick_card_id.dart';

/// Provides the persistence repository for home quick-access cards.
final homeQuickCardsRepositoryProvider =
    Provider<HomeQuickCardsRepository>(
  (ref) => const SharedPrefsHomeQuickCardsRepository(),
);

/// Manages ordered, per-session quick-access card selection on the home screen.
class HomeQuickCardsNotifier extends StateNotifier<List<HomeQuickCardId>> {
  final HomeQuickCardsRepository _repository;
  final String _sessionId;

  HomeQuickCardsNotifier(this._repository, this._sessionId)
      : super(List<HomeQuickCardId>.unmodifiable(HomeQuickCardId.defaultOrder)) {
    _load();
  }

  Future<void> _load() async {
    final loaded = await _repository.loadSelectedCards(_sessionId);
    if (!mounted) return;
    state = List<HomeQuickCardId>.unmodifiable(loaded);
  }

  /// Adds or removes [id]. Returns false if removing would violate minimum count.
  Future<bool> toggleCard(HomeQuickCardId id) async {
    final current = List<HomeQuickCardId>.from(state);
    if (current.contains(id)) {
      if (current.length <= HomeQuickCardId.minSelectedCount) {
        return false;
      }
      current.remove(id);
    } else {
      current.add(id);
    }
    state = List<HomeQuickCardId>.unmodifiable(current);
    await _repository.saveSelectedCards(_sessionId, current);
    return true;
  }

  /// Moves a selected card from [oldIndex] to final [targetIndex] (for onReorderItem).
  Future<void> reorderItem(int oldIndex, int targetIndex) async {
    final current = List<HomeQuickCardId>.from(state);
    if (oldIndex < 0 || oldIndex >= current.length) return;
    if (targetIndex < 0 || targetIndex >= current.length) return;
    if (oldIndex == targetIndex) return;
    final moved = current.removeAt(oldIndex);
    current.insert(targetIndex, moved);
    state = List<HomeQuickCardId>.unmodifiable(current);
    await _repository.saveSelectedCards(_sessionId, current);
  }

  /// Restores the default 3 quick-access cards (Telafi, Kıble, Altın Gün).
  Future<void> resetToDefaults() async {
    final defaults = List<HomeQuickCardId>.from(HomeQuickCardId.defaultOrder);
    state = List<HomeQuickCardId>.unmodifiable(defaults);
    await _repository.saveSelectedCards(_sessionId, defaults);
  }
}

/// Exposes the ordered list of active quick-access cards for the current session.
final homeQuickCardsProvider =
    StateNotifierProvider<HomeQuickCardsNotifier, List<HomeQuickCardId>>(
  (ref) {
    final sessionId = ref.watch(activeSessionProvider.select((s) => s.id));
    final repository = ref.watch(homeQuickCardsRepositoryProvider);
    return HomeQuickCardsNotifier(repository, sessionId);
  },
);
