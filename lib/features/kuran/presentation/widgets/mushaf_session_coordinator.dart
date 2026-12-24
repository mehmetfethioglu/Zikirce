import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/router/safe_navigation.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/tv_mode_provider.dart';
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
import '../../providers/kuran_providers.dart';
import '../../providers/tilavet_secdesi_session_tracker.dart';
import 'add_custom_quran_badge_sheet.dart';
import 'mushaf_exit_dialogs.dart';
import 'mushaf_hatim_auto_saver.dart';
import 'tilavet_secdesi_prompt_coordinator.dart';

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
  required TilavetSecdesiSessionTracker secdeTracker,
  required bool Function() isMounted,
}) async {
  final list = secdeTracker.getEncounteredItems();
  if (list.isEmpty || !isMounted()) {
    await secdeTracker.clearSessionAndPersisted();
    return;
  }
  await promptAndApplyTilavetSecdesi(
    context: context,
    ref: ref,
    secdes: list,
    isMounted: isMounted,
  );
  await secdeTracker.clearSessionAndPersisted();
}

Future<void> recordMushafFreeReadingProgress({
  required WidgetRef ref,
  required int delta,
}) async {
  final session = ref.read(activeSessionProvider);
  final db = ref.read(databaseProvider);
  final sessionRepo = ref.read(mushafSessionRepositoryProvider);
  final gamification = ref.read(gamificationNotifierProvider);
  final celebration = ref.read(celebrationProvider.notifier);
  final shareReminder = ref.read(shareReminderProvider.notifier);
  final badgeRefresh = ref.read(badgeRefreshTriggerProvider.notifier);

  final syncResult = await sessionRepo.recordFreeReadingProgress(
    delta: delta,
    sessionId: session.id,
    db: db,
  );
  await gamification.addGold(delta * 10);
  if (syncResult.goalNewlyClaimed) {
    await gamification.addGold(25);
    if (celebration.mounted) {
      celebration.trigger(
        CelebrationEvent.dailyGoalCompleted(
          goalTitle:
              'Günlük ${syncResult.kuranGoal} Sayfa Kur\'an Hedefi Tamamlandı! (+25 🪙)',
        ),
      );
    }
  }
  try {
    if (shareReminder.mounted) {
      shareReminder.setReminder(
        title: 'Kur’an-ı Kerim Tilaveti',
        subtitle:
            '${syncResult.newTodayPages} / ${syncResult.kuranGoal} sayfa okundu 📖',
        type: ShareReminderType.kuran,
        metadata: {
          'name': 'Kur’an-ı Kerim Tilaveti',
          'category': 'Kur’an',
          'count': syncResult.newTodayPages,
          'target': syncResult.kuranGoal,
        },
      );
    }
  } catch (e) {
    debugPrint('[mushaf_session_coordinator.dart] suppressed error: $e');
  }
  if (badgeRefresh.mounted) {
    badgeRefresh.state++;
  }
  CloudSyncEngine.instance
      .triggerDebouncedSync(null, delay: const Duration(seconds: 1));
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

Future<bool> completeMushafHatimAndShowDua({
  required BuildContext context,
  required WidgetRef ref,
  required dynamic activeHatim,
  required bool hasCompletedInSession,
  required MushafHatimAutoSaver? hatimAutoSaver,
  required bool Function() isMounted,
}) async {
  if (activeHatim == null) {
    await HatimDuasiModal.show(context);
    return hasCompletedInSession;
  }
  var completedNow = hasCompletedInSession;
  if (!completedNow) {
    final targetPages =
        (activeHatim.totalPages as int) > 0 ? activeHatim.totalPages as int : 605;
    try {
      await ref.read(hatimNotifierProvider).updateHatimPageProgress(
            hatimId: activeHatim.id as String,
            targetPage: targetPages,
          );
      hatimAutoSaver?.markCompleted();
      completedNow = true;
    } catch (e) {
      debugPrint('[mushaf_session_coordinator.dart] completeActiveHatim error: $e');
    }
  }
  if (isMounted() && context.mounted) {
    await HatimDuasiModal.show(
      context,
      completedHatim: activeHatim,
      isCompletionCelebration: true,
    );
  }
  return completedNow;
}

Future<bool> handleMushafScreenExit({
  required BuildContext context,
  required WidgetRef ref,
  required dynamic activeHatim,
  required int startPage,
  required int currentPage,
  required bool hasCompletedActiveHatimInSession,
  required MushafHatimAutoSaver? hatimAutoSaver,
  required TilavetSecdesiSessionTracker secdeTracker,
  required Future<void> Function(int page) saveIndependentPage,
  required bool Function() isMounted,
  Route<dynamic>? expectedRoute,
}) async {
  var completedHatim = hasCompletedActiveHatimInSession;
  if (ref.read(isTvModeProvider)) {
    await saveIndependentPage(currentPage);
    if (isMounted() && context.mounted) {
      safePopOrGo(
        context,
        fallbackLocation: '/kuran',
        expectedRoute: expectedRoute,
      );
    }
    return completedHatim;
  }
  if (activeHatim != null) {
    if (!completedHatim) {
      await hatimAutoSaver?.flushImmediate(currentPage);
      final didAdvance = (hatimAutoSaver?.hasSavedProgressInSession ?? false) ||
          currentPage > startPage;
      if (!isMounted() || !context.mounted) return completedHatim;
      final completed = await saveMushafHatimProgressOnExit(
        context: context,
        ref: ref,
        hatimId: activeHatim.id as String,
        hatimTotalPages: activeHatim.totalPages as int,
        hatimTitle: activeHatim.title as String,
        activeHatim: activeHatim,
        currentPage: currentPage,
        isMounted: isMounted,
        alreadyAutoSaved: hatimAutoSaver != null,
        didAdvanceInSession: didAdvance,
      );
      if (completed) {
        completedHatim = true;
        hatimAutoSaver?.markCompleted();
      }
    }
  } else {
    final delta = (currentPage - startPage).clamp(0, 605);
    if (delta > 0) {
      await recordMushafFreeReadingProgress(ref: ref, delta: delta);
    }
  }
  if (!isMounted() || !context.mounted) return completedHatim;
  await promptMushafSecdeDebtIfNeeded(
    context: context,
    ref: ref,
    secdeTracker: secdeTracker,
    isMounted: isMounted,
  );
  if (isMounted() && context.mounted) {
    safePopOrGo(
      context,
      fallbackLocation: '/kuran',
      expectedRoute: expectedRoute,
    );
  }
  return completedHatim;
}
