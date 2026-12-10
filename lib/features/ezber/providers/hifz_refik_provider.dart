import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/session/session_providers.dart';
import '../data/hifz_refik_repository.dart';
import '../domain/hifz_fsrs_models.dart';
import '../domain/hifz_refik_models.dart';
import 'ezber_providers.dart';

final hifzRefikRepositoryProvider = Provider<HifzRefikRepository>((ref) {
  return const HifzRefikRepository();
});

final hifzRefikControllerProvider =
    StateNotifierProvider<HifzRefikController, AsyncValue<HifzRefikState>>((ref) {
  final sessionId = ref.watch(activeSessionProvider.select((s) => s.id));
  final repo = ref.read(hifzRefikRepositoryProvider);
  return HifzRefikController(ref: ref, repo: repo, sessionId: sessionId);
});

/// Manages companion profiles and cross-verified Arz recitation logs.
class HifzRefikController extends StateNotifier<AsyncValue<HifzRefikState>> {
  final Ref ref;
  final HifzRefikRepository repo;
  final String sessionId;

  HifzRefikController({
    required this.ref,
    required this.repo,
    required this.sessionId,
  }) : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final loaded = await repo.load(sessionId);
      if (mounted) state = AsyncValue.data(loaded);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  Future<void> _commit(HifzRefikState next) async {
    state = AsyncValue.data(next);
    await repo.save(sessionId, next);
  }

  Future<void> updateMyName(String name) async {
    final current = state.valueOrNull ?? await repo.load(sessionId);
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _commit(current.copyWith(myDisplayName: trimmed));
  }

  Future<void> addOrSyncMember(HifzRefikMember member) async {
    final current = state.valueOrNull ?? await repo.load(sessionId);
    await _commit(HifzRefikRepository.upsertMember(current, member));
  }

  Future<void> addManualMember({
    required String name,
    required HifzRefikRole role,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final member = HifzRefikMember(
      id: 'manual_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      role: role,
      lastSyncedAt: DateTime.now(),
    );
    await addOrSyncMember(member);
  }

  Future<void> removeMember(String memberId) async {
    final current = state.valueOrNull ?? await repo.load(sessionId);
    await _commit(HifzRefikRepository.removeMember(current, memberId));
  }

  Future<void> logArzSession(HifzArzSession session) async {
    final current = state.valueOrNull ?? await repo.load(sessionId);
    await _commit(HifzRefikRepository.addArzSession(current, session));
  }

  /// Resolves an Arz session status and optionally commits an FSRS review grade.
  Future<void> resolveArzSession({
    required String arzId,
    required HifzArzStatus status,
    String? note,
    bool recordFsrs = false,
  }) async {
    final current = state.valueOrNull ?? await repo.load(sessionId);
    HifzArzSession? matched;
    for (final item in current.arzHistory) {
      if (item.id == arzId) {
        matched = item;
        break;
      }
    }
    final next = HifzRefikRepository.updateArzStatus(
      current,
      arzId: arzId,
      status: status,
      note: note,
    );
    await _commit(next);

    if (recordFsrs && matched != null) {
      final grade = status == HifzArzStatus.approved
          ? HifzReviewGrade.good
          : HifzReviewGrade.again;
      await ref.read(ezberNotifierProvider).submitFsrsReview(
            pageId: matched.pageNumber,
            grade: grade,
          );
    }
  }
}
