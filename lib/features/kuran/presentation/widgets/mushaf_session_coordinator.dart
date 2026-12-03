import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/celebration_service.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/session/session_providers.dart';
import '../../../dashboard/providers/share_reminder_provider.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/custom_badge_service.dart';
import '../../../hatim/presentation/widgets/hatim_duasi_modal.dart';
import '../../../hatim/providers/hatim_providers.dart';
import '../../data/mushaf_session_repository.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';
import '../../providers/tilavet_secdesi_provider.dart';
import 'add_custom_quran_badge_sheet.dart';
import 'mushaf_exit_dialogs.dart';
import 'tilavet_secdesi_exit_dialog.dart';

SureItem? detectSurahOnVisiblePages({
  required WidgetRef ref,
  required SureItem? targetSurah,
  required List<int> visiblePages,
  required int currentPage,
  required AsyncValue<QuranPageData> currentPageAsync,
}) {
  if (targetSurah != null) return targetSurah;
  SureItem? detected;
  for (final p in visiblePages) {
    final pAsync =
        p == currentPage ? currentPageAsync : ref.watch(quranPageDataProvider(p));
    pAsync.whenData((data) {
      if (detected != null) return;
      for (final ayat in data.quranAyats) {
        final surah = SurahDataProvider.surahs
            .where((item) => item.id == ayat.sureId)
            .firstOrNull;
        if (surah != null && ayat.ayetId == surah.ayetSayisi) {
          detected = surah;
          break;
        }
      }
    });
    if (detected != null) break;
  }
  return detected;
}

bool isVisibleSurahEnd({
  required WidgetRef ref,
  required SureItem? effectiveSurah,
  required List<int> visiblePages,
  required int currentPage,
  required AsyncValue<QuranPageData> currentPageAsync,
}) {
  if (effectiveSurah == null) return false;
  return visiblePages.any((p) {
    final pAsync =
        p == currentPage ? currentPageAsync : ref.watch(quranPageDataProvider(p));
    return pAsync.maybeWhen(
      data: (data) =>
          data.quranAyats.any((a) =>
              a.sureId == effectiveSurah.id &&
              a.ayetId == effectiveSurah.ayetSayisi) ||
          p >= SurahDataProvider.getSurahEndPage(effectiveSurah.id),
      orElse: () => p >= SurahDataProvider.getSurahEndPage(effectiveSurah.id),
    );
  });
}

Future<void> promptMushafSecdeDebtIfNeeded({
  required BuildContext context,
  required WidgetRef ref,
  required Set<int> encounteredSecdePages,
  required bool Function() isMounted,
}) async {
  if (encounteredSecdePages.isEmpty || !isMounted()) return;
  final list = encounteredSecdePages
      .map(TilavetSecdesiData.getSecdeForPage)
      .whereType<TilavetSecdeItem>()
      .toList();
  if (list.isNotEmpty) {
    final choice = await TilavetSecdesiExitDialog.show(
      context,
      encounteredSecdes: list,
    );
    if (choice == TilavetExitChoice.borcaEkle && isMounted()) {
      await ref
          .read(tilavetSecdesiDebtProvider.notifier)
          .incrementDebt(list.length);
      if (isMounted() && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Text('🕌 ', style: TextStyle(fontSize: 18)),
                Expanded(
                  child: Text(
                    '${list.length} tilâvet secdesi borcunuza eklendi.',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFD97706),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    }
  }
  encounteredSecdePages.clear();
}

Future<void> recordMushafFreeReadingProgress({
  required WidgetRef ref,
  required int delta,
}) async {
  final session = ref.read(activeSessionProvider);
  final db = ref.read(databaseProvider);
  final syncResult = await ref
      .read(mushafSessionRepositoryProvider)
      .recordFreeReadingProgress(
        delta: delta,
        sessionId: session.id,
        db: db,
      );
  await ref.read(gamificationNotifierProvider).addGold(delta * 10);
  if (syncResult.goalNewlyClaimed) {
    await ref.read(gamificationNotifierProvider).addGold(25);
    ref.read(celebrationProvider.notifier).trigger(
          CelebrationEvent.dailyGoalCompleted(
            goalTitle:
                'Günlük ${syncResult.kuranGoal} Sayfa Kur\'an Hedefi Tamamlandı! (+25 🪙)',
          ),
        );
  }
  try {
    ref.read(shareReminderProvider.notifier).setReminder(
      title: 'Kur’an-ı Kerim Tilaveti',
      subtitle: '${syncResult.newTodayPages} / ${syncResult.kuranGoal} sayfa okundu 📖',
      type: ShareReminderType.kuran,
      metadata: {
        'name': 'Kur’an-ı Kerim Tilaveti',
        'category': 'Kur’an',
        'count': syncResult.newTodayPages,
        'target': syncResult.kuranGoal,
      },
    );
  } catch (e) {
    debugPrint('[mushaf_session_coordinator.dart] suppressed error: $e');
  }
  ref.read(badgeRefreshTriggerProvider.notifier).state++;
  CloudSyncEngine.instance
      .triggerDebouncedSync(ref, delay: const Duration(seconds: 1));
}

Future<bool> saveMushafHatimProgressOnExit({
  required BuildContext context,
  required WidgetRef ref,
  required String hatimId,
  required int hatimTotalPages,
  required String hatimTitle,
  required dynamic activeHatim,
  required int currentPage,
  required bool Function() isMounted,
  bool alreadyAutoSaved = false,
  bool didAdvanceInSession = false,
}) async {
  final isLastPage = currentPage >= hatimTotalPages || currentPage >= 604;
  if (!isLastPage && alreadyAutoSaved) {
    final maxNonCompleting =
        ((hatimTotalPages > 0 ? hatimTotalPages : 604) - 1).clamp(0, 603);
    final targetPages = (currentPage - 1).clamp(0, maxNonCompleting);
    try {
      await ref.read(hatimNotifierProvider).updateHatimPageProgress(
            hatimId: hatimId,
            targetPage: targetPages,
          );
      if (didAdvanceInSession && isMounted() && context.mounted) {
        HapticService.targetReached();
        _showHatimSavedSnackBar(context, currentPage);
      }
    } catch (e) {
      debugPrint('[mushaf_session_coordinator.dart] auto-save exit error: $e');
    }
    return false;
  }

  final shouldSave = await showMushafHatimExitDialog(
    context: context,
    isLastPage: isLastPage,
    currentPage: currentPage,
    hatimTitle: hatimTitle,
  );
  if (shouldSave == null || !isMounted() || !context.mounted) return false;

  final isCompleted = isLastPage && shouldSave == true;
  final targetPages =
      isCompleted ? hatimTotalPages : (currentPage - 1).clamp(0, 605);
  try {
    await ref.read(hatimNotifierProvider).updateHatimPageProgress(
          hatimId: hatimId,
          targetPage: targetPages,
        );
    HapticService.targetReached();
    if (isCompleted && isMounted() && context.mounted) {
      await HatimDuasiModal.show(
        context,
        completedHatim: activeHatim,
        isCompletionCelebration: true,
      );
      return true;
    } else if (isMounted() && context.mounted) {
      _showHatimSavedSnackBar(context, currentPage);
    }
  } catch (e) {
    debugPrint('[mushaf_session_coordinator.dart] save error: $e');
  }
  return false;
}

void _showHatimSavedSnackBar(BuildContext context, int currentPage) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Text('📖 ', style: TextStyle(fontSize: 18)),
          Expanded(
            child: Text(
              'Hatim ilerlemeniz ($currentPage. Sayfa) kaydedildi.',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: const Color(0xFF2D7D76),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      duration: const Duration(seconds: 2),
    ),
  );
}

Future<void> promptCustomBadgeForSurahIfNeeded({
  required BuildContext context,
  required WidgetRef ref,
  required SureItem surah,
  required bool Function() isMounted,
}) async {
  final activeSession = ref.read(activeSessionProvider);
  final hasCustom = await CustomBadgeService.hasCustomBadgeForSurah(
    surah.id,
    activeSession.id,
  );
  const builtInIds = [18, 36, 48, 55, 56, 67, 78, 112, 113, 114];
  if (!hasCustom && !builtInIds.contains(surah.id) && isMounted() && context.mounted) {
    final shouldCreate = await showMushafSurahBadgePromptDialog(
      context: context,
      surahName: surah.name,
    );
    if (shouldCreate == true && isMounted() && context.mounted) {
      await AddCustomQuranBadgeSheet.show(
        context,
        initialSurahId: surah.id,
        onBadgeCreated: () =>
            ref.read(badgeRefreshTriggerProvider.notifier).state++,
      );
    }
  }
}
