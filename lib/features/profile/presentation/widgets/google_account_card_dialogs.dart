import 'package:flutter/material.dart';
import '../../../../core/services/kilerce_backup_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/google_auth_sync_service.dart';

class GoogleLogoIcon extends StatelessWidget {
  const GoogleLogoIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: const BoxDecoration(shape: BoxShape.circle),
      child: Center(
        child: Text(
          'G',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF4285F4),
            fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          ),
        ),
      ),
    );
  }
}

Future<void> showGoogleCloudBackupDialog({
  required BuildContext context,
  required CloudBackupInfo backup,
  required VoidCallback onFeedbackCheck,
  required void Function(String message, bool isError) onShowMessage,
}) {
  final dateStr = backup.modifiedTime != null
      ? '${backup.modifiedTime!.day}.${backup.modifiedTime!.month}.${backup.modifiedTime!.year} '
          '${backup.modifiedTime!.hour.toString().padLeft(2, '0')}:'
          '${backup.modifiedTime!.minute.toString().padLeft(2, '0')}'
      : 'Mevcut';

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.cloud_done_rounded, color: AppColors.primaryMint),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bulut Yedeği Bulundu',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Google Drive hesabınızda ($dateStr) tarihli bir OrganicScore yedeği tespit edildi.',
            style: const TextStyle(fontSize: 13, height: 1.3),
          ),
          const SizedBox(height: 12),
          const Text(
            'Cihazınızdaki profil ve rozetleri buluttaki bu yedekle geri yüklemek ister misiniz?',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            await GoogleAuthSyncService.instance.uploadToCloud();
            onFeedbackCheck();
            onShowMessage('Cihazdaki güncel profil buluta kaydedildi.', false);
          },
          child: const Text('Cihaz Verisini Koru'),
        ),
        ElevatedButton.icon(
          onPressed: () async {
            Navigator.pop(ctx);
            final success = await GoogleAuthSyncService.instance.restoreFromCloud();
            onFeedbackCheck();
            onShowMessage(
              success
                  ? "Profil ve rozetleriniz Google Drive'dan başarıyla yüklendi!"
                  : 'Yedek geri yüklenirken bir hata oluştu.',
              !success,
            );
          },
          icon: const Icon(Icons.download_rounded, size: 16),
          label: const Text('Buluttan Geri Yükle'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryEmerald,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    ),
  );
}

Future<void> showGoogleSignOutDialog({
  required BuildContext context,
  required void Function(String message) onSignedOut,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Google Oturumundan Çıkılsın mı?',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: const Text(
        'Google hesabınızın bağlantısı kesilecek. Cihazınızdaki rozetler, puanlar ve tarama geçmişiniz kesinlikle silinmez, yerel olarak korunur.',
        style: TextStyle(fontSize: 13, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(ctx);
            await GoogleAuthSyncService.instance.signOut();
            onSignedOut('Google oturumu kapatıldı. Verileriniz cihazınızda korundu.');
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.dangerRed,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Çıkış Yap'),
        ),
      ],
    ),
  );
}

Future<void> showGoogleOfflineRestoreDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _GoogleOfflineRestoreDialog(),
  );
}

class _GoogleOfflineRestoreDialog extends StatefulWidget {
  const _GoogleOfflineRestoreDialog();

  @override
  State<_GoogleOfflineRestoreDialog> createState() =>
      _GoogleOfflineRestoreDialogState();
}

class _GoogleOfflineRestoreDialogState extends State<_GoogleOfflineRestoreDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final jsonStr = _controller.text.trim();
    if (jsonStr.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await KilerceBackupService.importFullBackupJson(jsonStr);
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: success ? AppColors.primaryEmerald : AppColors.dangerRed,
        content: Text(
          success
              ? 'Kiler, tarif ve profil verileriniz başarıyla geri yüklendi!'
              : 'Hata: Geçersiz yedekleme dosyası formatı.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'JSON Yedeğinden Yükle',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daha önce kopyaladığınız JSON yedek metnini buraya yapıştırın:',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: '{"app": "Kilerce", ...}',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryEmerald,
            foregroundColor: Colors.white,
          ),
          child: const Text('Geri Yükle'),
        ),
      ],
    );
  }
}
