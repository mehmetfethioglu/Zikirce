import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/tilavet_secdesi_provider.dart';
import '../../providers/tilavet_secdesi_session_tracker.dart';
import 'tilavet_secdesi_exit_dialog.dart';

/// Önceki oturumda tamamlanmadan kalan secde âyetleri varsa kurtarma popup'ı gösterir.
Future<void> recoverPendingSecdeSession({
  required BuildContext context,
  required WidgetRef ref,
  required TilavetSecdesiSessionTracker tracker,
  required Iterable<int> currentVisiblePages,
  required bool Function() isMounted,
}) async {
  final pending = await tracker.loadPreviousSessionPending();
  if (pending.isEmpty || !isMounted() || !context.mounted) return;
  await promptAndApplyTilavetSecdesi(
    context: context,
    ref: ref,
    secdes: pending,
    isMounted: isMounted,
    isPreviousSessionRecovery: true,
  );
  if (isMounted()) {
    await tracker.markPreviousSessionResolved(
      pending.map((e) => e.page),
      currentVisiblePages: currentVisiblePages,
    );
  } else {
    await tracker.clearSessionAndPersisted();
  }
}

/// Okuma veya önceki oturum kurtarma sonrası tilâvet secdesi onay akışını yönetir.
Future<TilavetSecdesiPromptResult?> promptAndApplyTilavetSecdesi({
  required BuildContext context,
  required WidgetRef ref,
  required List<TilavetSecdeItem> secdes,
  required bool Function() isMounted,
  bool isPreviousSessionRecovery = false,
}) async {
  if (secdes.isEmpty || !isMounted() || !context.mounted) return null;

  final result = await TilavetSecdesiExitDialog.showPrompt(
    context,
    encounteredSecdes: secdes,
    isPreviousSessionRecovery: isPreviousSessionRecovery,
  );
  if (result == null || !isMounted()) return result;

  final debtToAdd = result.debtCountToAdd;
  if (debtToAdd > 0) {
    await ref.read(tilavetSecdesiDebtProvider.notifier).incrementDebt(debtToAdd);
    CloudSyncEngine.instance
        .triggerDebouncedSync(ref, delay: const Duration(seconds: 1));
    if (isMounted() && context.mounted) {
      _showSecdeFeedbackSnackBar(
        context: context,
        emoji: '🕌 ',
        message: '$debtToAdd tilâvet secdesi borcunuza eklendi.',
        backgroundColor: const Color(0xFFD97706),
      );
    }
  } else if (result.choice == TilavetExitChoice.edaEttim &&
      isMounted() &&
      context.mounted) {
    _showSecdeFeedbackSnackBar(
      context: context,
      emoji: '✨ ',
      message: 'Allah kabul etsin. Tilâvet secdesi borç olarak eklenmedi.',
      backgroundColor: const Color(0xFF0F766E),
    );
  }

  return result;
}

void _showSecdeFeedbackSnackBar({
  required BuildContext context,
  required String emoji,
  required String message,
  required Color backgroundColor,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  );
}
