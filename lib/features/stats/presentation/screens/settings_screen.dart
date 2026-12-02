import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../release_notes/domain/release_notes_catalog.dart';
import '../../../release_notes/presentation/widgets/release_notes_sheet.dart';
import '../widgets/stats_settings_section.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            StatsSettingsSection(
              progress: progress,
              onResetRequested: () => _confirmReset(context, ref),
            ),
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: () => showReleaseNotesSheet(context, showHistory: true),
                child: Text(
                  'Cühela v$kCurrentAppVersion',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: palette.inkMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlerlemeyi Sıfırla'),
        content: const Text(
          'Tamamlanan vecizeler, günlük seri ve kelime ustalığı başlangıç durumuna dönecek. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(progressControllerProvider.notifier).resetProgress();
      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }
}
