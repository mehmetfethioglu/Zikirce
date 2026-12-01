import 'package:flutter/material.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';

abstract final class SessionManagementDialogs {
  static Future<String?> showPinActionSheet(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final colors = context.colors;
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.bottomSheetBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PIN Güvenliği Yönetimi',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Icon(Icons.pin_rounded, color: colors.accent),
                  title: const Text('PIN Kodunu Değiştir'),
                  onTap: () => Navigator.of(ctx).pop('change'),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.lock_open_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'PIN Korumasını Kaldır',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () => Navigator.of(ctx).pop('remove'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<String?> showGoogleActionSheet(
    BuildContext context,
    UserSession session,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final colors = context.colors;
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.bottomSheetBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Google Bulut Hesabı',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  session.email ?? '',
                  style:
                      TextStyle(fontSize: 13, color: colors.secondaryTextAlt),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading:
                      const Icon(Icons.sync_rounded, color: Colors.blueAccent),
                  title: const Text('Bulut Yedeğinden Bilgileri Yenile'),
                  subtitle: const Text(
                    'Buluttaki kullanıcı adı ve profil resmini günceller',
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () => Navigator.of(ctx).pop('sync'),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.cloud_off_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Google Bağlantısını Kes',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () => Navigator.of(ctx).pop('disconnect'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<bool> confirmDisconnectGoogle(
    BuildContext context,
    UserSession session,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Google Bağlantısını Kes'),
        content: Text(
          '${session.email} hesabının bu profille olan bulut bağlantısı kesilsin mi? (Yerel verileriniz korunacaktır)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Bağlantıyı Kes'),
          ),
        ],
      ),
    );
    return result == true;
  }

  static Future<bool> confirmDeleteSession(
    BuildContext context,
    UserSession session,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('${session.displayName} Profilini Sil'),
        content: const Text(
          'Bu oturumu ve cihaza ait tüm yerel verilerini kalıcı olarak silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Kalıcı Olarak Sil'),
          ),
        ],
      ),
    );
    return result == true;
  }
}
