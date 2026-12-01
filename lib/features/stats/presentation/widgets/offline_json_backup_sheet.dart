import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../progress/state/progress_controller.dart';

Future<void> showOfflineJsonBackupSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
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
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Çevrimdışı JSON Yedek', style: theme.textTheme.headlineSmall),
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
    );
  }
}
