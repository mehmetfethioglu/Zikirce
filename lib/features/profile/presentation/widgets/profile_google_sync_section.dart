import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/google_auth_sync_service.dart';
import '../../domain/user_profile_service.dart';

/// Google account connection and Drive backup sync section embedded in profile header.
class ProfileGoogleSyncSection extends StatelessWidget {
  final UserProfile profile;
  final bool isDark;

  const ProfileGoogleSyncSection({
    super.key,
    required this.profile,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (profile.isGoogleConnected) {
      return _ConnectedGoogleCard(profile: profile, isDark: isDark);
    }
    return _DisconnectedGoogleCard(isDark: isDark);
  }
}

class _ConnectedGoogleCard extends StatelessWidget {
  final UserProfile profile;
  final bool isDark;

  const _ConnectedGoogleCard({required this.profile, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isSyncing = GoogleAuthSyncService.instance.isSyncing;
    final String lastBackupText = profile.lastBackupTimestamp != null
        ? DateTime.fromMillisecondsSinceEpoch(profile.lastBackupTimestamp!)
            .toLocal()
            .toString()
            .substring(0, 16)
        : 'Henüz eşitlenmedi';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.primaryEmerald.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.cloud_sync_rounded, color: AppColors.primaryMint, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.googleEmail ?? '',
                  style: TextStyle(color: context.textPrimaryColor, fontSize: 12.5, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Son Eşitleme: $lastBackupText',
                  style: TextStyle(color: context.textSecondaryColor, fontSize: 10.5),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: isSyncing ? null : () => _handleManualSync(context),
            icon: isSyncing
                ? const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.sync_rounded, size: 14),
            label: Text(isSyncing ? '...' : 'Eşitle', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(60, 32),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: isSyncing ? null : () => _confirmSignOut(context),
            icon: const Icon(Icons.logout_rounded, size: 17, color: AppColors.dangerRed),
            tooltip: 'Oturumu Kapat',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _DisconnectedGoogleCard extends StatelessWidget {
  final bool isDark;

  const _DisconnectedGoogleCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isSyncing = GoogleAuthSyncService.instance.isSyncing;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Row(
        children: [
          const _GoogleLogoBadge(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Google ile Bağlan',
                  style: TextStyle(color: context.textPrimaryColor, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  'Rozetlerini ve seviyeni bulutta koru',
                  style: TextStyle(color: context.textSecondaryColor, fontSize: 11),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: isSyncing ? null : () => _handleGoogleSignIn(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF3C4043),
              elevation: 1,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: const Size(75, 34),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFFDADCE0), width: 1),
              ),
            ),
            child: isSyncing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryEmerald),
                  )
                : const Text(
                    'Giriş Yap',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF3C4043)),
                  ),
          ),
        ],
      ),
    );
  }
}

class _GoogleLogoBadge extends StatelessWidget {
  const _GoogleLogoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))],
      ),
      child: const Center(
        child: Text('G', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
      ),
    );
  }
}

Future<void> _handleGoogleSignIn(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await GoogleAuthSyncService.instance.signIn();
  if (!context.mounted || result.isCancelled) return;

  if (!result.isSuccess) {
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.dangerRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(result.errorMessage ?? 'Giriş yapılamadı.'),
      ),
    );
    return;
  }

  if (result.cloudBackup != null && result.cloudBackup!.exists) {
    showCloudBackupFoundDialog(context, result.cloudBackup!);
    return;
  }

  await GoogleAuthSyncService.instance.uploadToCloud();
  if (!context.mounted) return;
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: AppColors.primaryEmerald,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: const Text('Google hesabınız bağlandı ve verileriniz buluta yedeklendi!'),
    ),
  );
}

Future<void> _handleManualSync(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final success = await GoogleAuthSyncService.instance.uploadToCloud();
  if (!context.mounted) return;
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: success ? AppColors.primaryEmerald : AppColors.dangerRed,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Text(
        success
            ? 'Tüm rozet ve profil verileri Google Drive ile eşitlendi.'
            : (GoogleAuthSyncService.instance.lastSyncMessage ?? 'Eşitleme sırasında bir hata oluştu.'),
      ),
    ),
  );
}

void _confirmSignOut(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Google Oturumundan Çıkılsın mı?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      content: const Text(
        'Google hesabınızın bağlantısı kesilecek. Cihazınızdaki rozetler, puanlar ve verileriniz korunur.',
        style: TextStyle(fontSize: 13, height: 1.4),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(ctx);
            await GoogleAuthSyncService.instance.signOut();
            messenger.showSnackBar(
              const SnackBar(content: Text('Google oturumu kapatıldı. Verileriniz yerel olarak korundu.')),
            );
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRed, foregroundColor: Colors.white),
          child: const Text('Çıkış Yap'),
        ),
      ],
    ),
  );
}

void showCloudBackupFoundDialog(BuildContext context, CloudBackupInfo backup) {
  final messenger = ScaffoldMessenger.of(context);
  final mod = backup.modifiedTime;
  final dateStr = mod != null
      ? '${mod.day}.${mod.month}.${mod.year} ${mod.hour.toString().padLeft(2, '0')}:${mod.minute.toString().padLeft(2, '0')}'
      : 'Mevcut';

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.cloud_done_rounded, color: AppColors.primaryMint),
          SizedBox(width: 10),
          Text('Bulut Yedeği Bulundu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
            messenger.showSnackBar(
              const SnackBar(backgroundColor: AppColors.primaryEmerald, content: Text('Cihazdaki güncel profil buluta kaydedildi.')),
            );
          },
          child: const Text('Cihaz Verisini Koru'),
        ),
        ElevatedButton.icon(
          onPressed: () async {
            Navigator.pop(ctx);
            final success = await GoogleAuthSyncService.instance.restoreFromCloud();
            messenger.showSnackBar(
              SnackBar(
                backgroundColor: success ? AppColors.primaryEmerald : AppColors.dangerRed,
                content: Text(
                  success
                      ? 'Profil ve rozetleriniz Google Drive\'dan başarıyla yüklendi!'
                      : 'Yedek geri yüklenirken bir hata oluştu.',
                ),
              ),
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
