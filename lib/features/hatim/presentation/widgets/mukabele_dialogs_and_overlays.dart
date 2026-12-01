import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../kuran/data/tilavet_secdesi_data.dart';
import '../../../kuran/presentation/widgets/desktop_mushaf_nav_button.dart';
import '../../../kuran/presentation/widgets/tilavet_secdesi_exit_dialog.dart';
import '../../../kuran/providers/tilavet_secdesi_provider.dart';

/// Mukabele'de bir cüz tamamlandığında gösterilen tebrik penceresi.
void showMukabeleJuzCompletedDialog(BuildContext context, int juzNo) {
  HapticService.targetReached();
  showDialog<void>(
    context: context,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      return AlertDialog(
        backgroundColor: isDark ? AppColors.darkCard : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Text('🎉 ', style: TextStyle(fontSize: 24)),
            Expanded(
              child: Text(
                '$juzNo. Cüz Tamamlandı!',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.emerald800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Tebrikler! Mukabele ile $juzNo. cüzü tamamladınız. İlerlemeniz ve okuma hedefleriniz kaydedildi.',
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.black87,
            height: 1.4,
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isDark ? AppColors.gold500 : AppColors.emerald700,
              foregroundColor: isDark ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Devam Et',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    },
  );
}

/// Çıkışta karşılaşılan tilâvet secde sayfalarını borç olarak kaydetme akışını yönetir.
Future<void> handleMukabeleSecdeExitDialog({
  required BuildContext context,
  required WidgetRef ref,
  required Set<int> encounteredSecdePages,
}) async {
  if (encounteredSecdePages.isEmpty || !context.mounted) return;
  final list = encounteredSecdePages
      .map((p) => TilavetSecdesiData.getSecdeForPage(p))
      .whereType<TilavetSecdeItem>()
      .toList();
  if (list.isNotEmpty) {
    final choice =
        await TilavetSecdesiExitDialog.show(context, encounteredSecdes: list);
    if (choice == TilavetExitChoice.borcaEkle && context.mounted) {
      await ref
          .read(tilavetSecdesiDebtProvider.notifier)
          .incrementDebt(list.length);
      if (context.mounted) {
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

/// Klavye ve TV kumanda yön/oynatma tuşlarını Mukabele aksiyonlarına yönlendirir.
KeyEventResult handleMukabeleKeyEvent({
  required KeyEvent event,
  required int currentPage,
  required ValueChanged<int> onGoToPage,
  required VoidCallback onTogglePlayPause,
  required VoidCallback onPreviousAyah,
  required VoidCallback onNextAyah,
}) {
  if (event is! KeyDownEvent) return KeyEventResult.ignored;
  final key = event.logicalKey;
  if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.pageDown) {
    if (currentPage < 605) onGoToPage(currentPage + 1);
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.pageUp) {
    if (currentPage > 1) onGoToPage(currentPage - 1);
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.select ||
      key == LogicalKeyboardKey.gameButtonA ||
      key == LogicalKeyboardKey.enter ||
      key == LogicalKeyboardKey.numpadEnter ||
      key == LogicalKeyboardKey.space ||
      key == LogicalKeyboardKey.mediaPlayPause) {
    onTogglePlayPause();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.arrowUp ||
      key == LogicalKeyboardKey.mediaTrackPrevious ||
      key == LogicalKeyboardKey.mediaRewind) {
    onPreviousAyah();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.arrowDown ||
      key == LogicalKeyboardKey.mediaTrackNext ||
      key == LogicalKeyboardKey.mediaFastForward) {
    onNextAyah();
    return KeyEventResult.handled;
  }
  return KeyEventResult.ignored;
}

/// Sayfa tamamlandığında 2 saniyelik geçiş bildirim bandı.
class MukabeleTransitionBanner extends StatelessWidget {
  final bool isVisible;
  final String text;
  final bool isTvMode;

  const MukabeleTransitionBanner({
    super.key,
    required this.isVisible,
    required this.text,
    required this.isTvMode,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 20,
      right: 20,
      bottom: isTvMode ? 24 : 120,
      child: AnimatedOpacity(
        opacity: isVisible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 250),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF165241).withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold400, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.gold400, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Masaüstü & TV görünümünde sağ/sol ileri-geri sayfa okları.
class MukabeleSideNavOverlay extends StatelessWidget {
  final int currentPage;
  final bool isTvMode;
  final bool isDark;
  final ValueChanged<int> onGoToPage;

  const MukabeleSideNavOverlay({
    super.key,
    required this.currentPage,
    required this.isTvMode,
    required this.isDark,
    required this.onGoToPage,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          if (currentPage < 605)
            Positioned(
              left: 14,
              top: 0,
              bottom: isTvMode ? 0 : 120,
              child: Center(
                child: DesktopMushafNavButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Sonraki Sayfa (Sol Ok)',
                  onPressed: () => onGoToPage(currentPage + 1),
                  isDark: isDark,
                ),
              ),
            ),
          if (currentPage > 1)
            Positioned(
              right: 14,
              top: 0,
              bottom: isTvMode ? 0 : 120,
              child: Center(
                child: DesktopMushafNavButton(
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Önceki Sayfa (Sağ Ok)',
                  onPressed: () => onGoToPage(currentPage - 1),
                  isDark: isDark,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
