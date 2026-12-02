import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../progress/state/progress_controller.dart';

Future<void> showOfflineJsonBackupSheet(BuildContext context) {
  return showModernPopup<void>(
    context: context,
    builder: (_) => const _OfflineJsonBackupSheet(),
  );
}

class _OfflineJsonBackupSheet extends ConsumerStatefulWidget {
  const _OfflineJsonBackupSheet();

  @override
  ConsumerState<_OfflineJsonBackupSheet> createState() =>
      _OfflineJsonBackupSheetState();
}

class _OfflineJsonBackupSheetState
    extends ConsumerState<_OfflineJsonBackupSheet> {
  final _controller = TextEditingController();
  String? _statusText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _copyExport() async {
    final json =
        ref.read(progressControllerProvider.notifier).exportProgressJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    setState(() => _statusText = 'Yedek verisi panoya kopyalandı.');
  }

  Future<void> _importPasted() async {
    final ok = await ref
        .read(progressControllerProvider.notifier)
        .importProgressJson(_controller.text);
    if (!mounted) return;
    if (!ok) {
      setState(() => _statusText = 'Geçersiz JSON yedek verisi.');
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('JSON yedeği geri yüklendi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.border, width: 1.4),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Çevrimdışı JSON Yedek', style: theme.textTheme.headlineSmall)),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _copyExport,
              icon: const Icon(Icons.copy_all_rounded),
              label: const Text('Mevcut Yedeği Panoya Kopyala'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Yedek JSON Yapıştır',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _importPasted,
              icon: const Icon(Icons.restore_page_outlined),
              label: const Text('Yapıştırılan Yedeği Yükle'),
            ),
            if (_statusText != null) ...[
              const SizedBox(height: 8),
              Text(_statusText!, style: TextStyle(color: palette.inkMuted)),
            ],
          ],
        ),
      ),
    );
  }
}
