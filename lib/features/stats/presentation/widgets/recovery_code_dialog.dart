import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_palette.dart';

Future<void> showRecoveryCodeDialog(BuildContext context, String code) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _RecoveryCodeDialog(code: code),
  );
}

class _RecoveryCodeDialog extends StatelessWidget {
  const _RecoveryCodeDialog({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AlertDialog(
      title: const Text('Kurtarma Kodun'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Uygulamayı silersen veya yeni cihaza geçersen bu kod ile tüm ilerlemeni geri yükleyebilirsin.',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.border),
            ),
            child: SelectableText(
              code,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: palette.ink,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Bu kodu güvenli bir yere kaydet. Yeni bir kod oluşturduğunda eski kod geçersiz olur.',
            style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: code));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Kurtarma kodu panoya kopyalandı')),
            );
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Kodu Kopyala'),
        ),
      ],
    );
  }
}
