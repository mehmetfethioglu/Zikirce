import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../providers/ezber_providers.dart';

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
    BuildContext context,
    List<MemorizationPlan> plans,
  ) {
    final plansMap = {for (final p in plans) p.pageId: p.state};
    showDialog<void>(
      context: context,
      builder: (_) => _DersCetveliDialog(plansMap: plansMap),
    );
  }
}

class _DersCetveliDialog extends StatelessWidget {
  final Map<int, int> plansMap;

  const _DersCetveliDialog({required this.plansMap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emptyColor =
        isDark ? const Color(0xFF2C3933) : const Color(0xFFE2ECE8);
    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E2622) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Row(
        children: [
          Text('📊 ', style: TextStyle(fontSize: 20)),
          Text(
            '30x20 Ders Cetveli',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: 380,
        child: Column(
          children: [
            const Text(
              '30 Cüz x 20 Sayfa Osmanlı İlerleme Haritası',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 20,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                ),
                itemCount: 600,
                itemBuilder: (_, idx) {
                  final page = idx + 1;
                  final state = plansMap[page] ?? 0;
                  var cellColor = emptyColor;
                  if (state == 1) cellColor = const Color(0xFFEF4444);
                  if (state == 2) cellColor = const Color(0xFFF59E0B);
                  if (state >= 3) cellColor = const Color(0xFF10B981);
                  return Tooltip(
                    message: 'Sayfa $page',
                    child: Container(
                      decoration: BoxDecoration(
                        color: cellColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CetvelLegendItem(label: 'Boş', color: emptyColor),
                const _CetvelLegendItem(
                  label: 'Ham',
                  color: Color(0xFFEF4444),
                ),
                const _CetvelLegendItem(
                  label: 'Pişmiş',
                  color: Color(0xFFF59E0B),
                ),
                const _CetvelLegendItem(
                  label: 'Has',
                  color: Color(0xFF10B981),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}

class _CetvelLegendItem extends StatelessWidget {
  final String label;
  final Color color;

  const _CetvelLegendItem({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
