import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../namaz_vakitleri/presentation/widgets/kaza_manager_sheet.dart';
import '../../../../namaz_vakitleri/providers/prayer_providers.dart';
import '../kaza_tasks_horizontal_list.dart';

/// Hızlı erişim şeridinden açılan Telafi Görevleri (Kaza) alt penceresi.
class HomeKazaTasksSheet extends StatelessWidget {
  const HomeKazaTasksSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HomeKazaTasksSheet(),
    );
  }

  void _openKazaMeltModal(
    BuildContext parentContext,
    String prayerName,
    int count,
  ) {
    showModalBottomSheet<void>(
      context: parentContext,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _KazaMeltBottomSheet(
        parentContext: parentContext,
        prayerName: prayerName,
        count: count,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.isTurkish ? 'Telafi Görevleri' : 'Make-up Tasks',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    showModalBottomSheet<void>(
                      context: context,
                      useRootNavigator: true,
                      useSafeArea: true,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const KazaManagerSheet(),
                    );
                  },
                  icon: Icon(Icons.tune_rounded, size: 16, color: colors.accent),
                  label: Text(
                    l10n.isTurkish ? 'Yönet' : 'Manage',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: colors.accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            KazaTasksHorizontalList(
              onTaskTap: (prayerName, count) =>
                  _openKazaMeltModal(context, prayerName, count),
            ),
          ],
        ),
      ),
    );
  }
}

class _KazaMeltBottomSheet extends ConsumerWidget {
  final BuildContext parentContext;
  final String prayerName;
  final int count;

  const _KazaMeltBottomSheet({
    required this.parentContext,
    required this.prayerName,
    required this.count,
  });

  Future<void> _addDebt(BuildContext sheetCtx, WidgetRef ref) async {
    try {
      await ref.read(kazaNotifierProvider).adjustKaza(prayerName, 1);
    } catch (e) {
      debugPrint('[HomeKazaSheet] adjustKaza error: $e');
    }
    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
  }

  Future<void> _performDebt(
    BuildContext sheetCtx,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    try {
      await ref.read(kazaNotifierProvider).performKaza(prayerName);
    } catch (e) {
      debugPrint('[HomeKazaSheet] performKaza error: $e');
    }
    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
    if (parentContext.mounted) {
      final message = prayerName == 'Oruç'
          ? (l10n.isTurkish
              ? 'Allah kabul etsin, oruç kazası kaydedildi.'
              : 'May Allah accept it, missed fast recorded.')
          : (l10n.isTurkish
              ? '$prayerName kaza namazı kaydedildi.'
              : '$prayerName missed prayer recorded.');
      ScaffoldMessenger.of(parentContext)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isFasting = prayerName == 'Oruç';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isFasting
                  ? (l10n.isTurkish
                      ? 'Oruç Kazası Telafisi'
                      : 'Missed Fasting Make-up')
                  : (l10n.isTurkish
                      ? '$prayerName Namazı Kaza Telafisi'
                      : '$prayerName Missed Prayer Make-up'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFasting
                  ? (l10n.isTurkish
                      ? 'Mevcut Kaza Borcu: $count Gün'
                      : 'Current Missed Debt: $count Days')
                  : (l10n.isTurkish
                      ? 'Mevcut Kaza Borcu: $count Vakit'
                      : 'Current Missed Debt: $count Times'),
              style: TextStyle(fontSize: 14, color: colors.secondaryTextAlt),
            ),
            const SizedBox(height: 20),
            _KazaMeltActionRow(
              isFasting: isFasting,
              onAddDebt: () => _addDebt(context, ref),
              onPerformDebt: () => _performDebt(context, ref, l10n),
            ),
          ],
        ),
      ),
    );
  }
}

class _KazaMeltActionRow extends StatelessWidget {
  final bool isFasting;
  final VoidCallback onAddDebt;
  final VoidCallback onPerformDebt;

  const _KazaMeltActionRow({
    required this.isFasting,
    required this.onAddDebt,
    required this.onPerformDebt,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.primaryText,
              side: BorderSide(color: colors.borderStroke),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onAddDebt,
            child: Text(
              isFasting
                  ? (l10n.isTurkish ? '+1 Gün Ekle' : '+1 Add Day')
                  : (l10n.isTurkish ? '+1 Kaza Ekle' : '+1 Add Missed'),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onPerformDebt,
            child: Text(
              isFasting
                  ? (l10n.isTurkish ? 'Tutuldu (-1)' : 'Fasted (-1)')
                  : (l10n.isTurkish ? 'Kılındı (-1)' : 'Prayed (-1)'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
