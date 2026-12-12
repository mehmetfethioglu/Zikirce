import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Çalışma alanı şifreleme anahtarını QR kod olarak gösteren eşleştirme diyalogu.
Future<void> showCloudPairingQrDialog(
  BuildContext context, {
  required String activeKey,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _CloudPairingQrDialog(activeKey: activeKey),
  );
}

class _CloudPairingQrDialog extends StatelessWidget {
  final String activeKey;

  const _CloudPairingQrDialog({required this.activeKey});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Cihaz Eşleştirme QR Kodu',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 220,
                height: 220,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: CustomPaint(
                  size: const Size.square(200),
                  painter: QrPainter(
                    data: activeKey,
                    version: QrVersions.auto,
                    gapless: true,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Eski veya özel anahtarlı yedekleri açmak için diğer cihazda anahtarı kopyalayıp yapıştırabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () => Clipboard.setData(ClipboardData(text: activeKey)),
          icon: const Icon(Icons.copy_rounded, size: 16),
          label: const Text('Anahtarı Kopyala'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}
