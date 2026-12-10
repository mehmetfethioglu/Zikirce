import 'package:flutter/material.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../providers/ezber_providers.dart';
import 'hifz_ders_cetveli_dialog.dart';

abstract final class MemorizationDialogs {
  static void showAddPage(
    BuildContext context,
    EzberNotifier notifier, {
    required int initialPage,
  }) {
    var selectedPage = initialPage;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Yeni Ezber Sayfası',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Ezber planına eklemek istediğiniz sayfa numarasını seçin:',
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: selectedPage > 1
                        ? () => setDialogState(() => selectedPage--)
                        : null,
                  ),
                  Text(
                    'Sayfa $selectedPage',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D7D76),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: selectedPage < 604
                        ? () => setDialogState(() => selectedPage++)
                        : null,
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D7D76),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                notifier.addPageToPlan(selectedPage, null);
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Sayfa $selectedPage ezber planına eklendi.',
                    ),
                  ),
                );
              },
              child: const Text('Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  static void showDersCetveli(
    BuildContext context, {
    required Map<int, HifzPageStatus> statusesByPage,
    ValueChanged<int>? onStartTalim,
    ValueChanged<int>? onAddPageToPlan,
  }) {
    HifzDersCetveliDialog.show(
      context,
      statusesByPage: statusesByPage,
      onStartTalim: onStartTalim,
      onAddPageToPlan: onAddPageToPlan,
    );
  }
}
