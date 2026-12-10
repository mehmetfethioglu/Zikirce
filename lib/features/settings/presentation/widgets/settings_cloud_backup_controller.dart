import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/google_drive_backup_provider.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/google_drive_backup_service.dart';
import '../../../../core/services/google_drive_error_mapper.dart';
import '../../../../core/services/google_oauth_sheet.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../hatim/providers/hatim_providers.dart';
import '../../providers/settings_provider.dart';

/// Bulut ve yerel yedekleme durum modeli.
class CloudBackupViewState {
  final bool isGoogleSignedIn;
  final String googleUserEmail;
  final String googleUserName;
  final String lastBackupTime;
  final bool isAutoBackupEnabled;
  final bool isProcessing;

  const CloudBackupViewState({
    this.isGoogleSignedIn = false,
    this.googleUserEmail = '',
    this.googleUserName = '',
    this.lastBackupTime = 'Yükleniyor...',
    this.isAutoBackupEnabled = false,
    this.isProcessing = false,
  });

  CloudBackupViewState copyWith({
    bool? isGoogleSignedIn,
    String? googleUserEmail,
    String? googleUserName,
    String? lastBackupTime,
    bool? isAutoBackupEnabled,
    bool? isProcessing,
  }) {
    return CloudBackupViewState(
      isGoogleSignedIn: isGoogleSignedIn ?? this.isGoogleSignedIn,
      googleUserEmail: googleUserEmail ?? this.googleUserEmail,
      googleUserName: googleUserName ?? this.googleUserName,
      lastBackupTime: lastBackupTime ?? this.lastBackupTime,
      isAutoBackupEnabled: isAutoBackupEnabled ?? this.isAutoBackupEnabled,
      isProcessing: isProcessing ?? this.isProcessing,
    );
  }
}

/// Bulut (Google Drive) ve yerel yedekleme akışları koordinatörü.
class SettingsCloudBackupActions {
  static Future<CloudBackupViewState> loadStatus(WidgetRef ref) async {
    try {
      final service = ref.read(googleDriveBackupServiceProvider);
      return CloudBackupViewState(
        isGoogleSignedIn: await service.isSignedIn(),
        googleUserEmail: await service.getUserEmail() ?? '',
        googleUserName: await service.getUserName() ?? '',
        lastBackupTime: await service.getLastBackupTimeFormatted(),
        isAutoBackupEnabled: await service.isAutoBackupEnabled(),
      );
    } catch (e, stack) {
      debugPrint('[SettingsCloudBackup] loadStatus error: $e\n$stack');
      return const CloudBackupViewState(isGoogleSignedIn: false);
    }
  }

  static Future<bool> signIn(BuildContext context, WidgetRef ref) async {
    final activeSession = ref.read(activeSessionProvider);
    final success =
        await GoogleOAuthSheet.startOAuth(context, sessionId: activeSession.id);
    if (!success) return false;
    GoogleDriveBackupService.resetAutoBackupBackoff();
    CloudSyncEngine.instance.resetAuthBackoff();
    final sp = await SharedPreferences.getInstance();
    final isDefault = activeSession.id == UserSession.defaultSessionId;
    final email = sp.getString('GoogleDrive_UserEmail_${activeSession.id}') ??
        (isDefault ? sp.getString('GoogleDrive_UserEmail') : null);
    if (email != null && email.isNotEmpty) {
      await ref
          .read(sessionProvider.notifier)
          .updateSession(activeSession.copyWith(isCloud: true, email: email));
    }
    return true;
  }

  static Future<void> signOut(WidgetRef ref) async {
    await ref.read(googleDriveBackupServiceProvider).signOut();
    CloudSyncEngine.instance.resetAuthBackoff();
    final active = ref.read(activeSessionProvider);
    await ref
        .read(sessionProvider.notifier)
        .updateSession(active.copyWith(isCloud: false, email: null));
  }

  static Future<void> invalidateAllAfterRestore(WidgetRef ref) async {
    ref.invalidate(databaseProvider);
    await ref.read(userSettingsProvider.notifier).reloadSettings();
    ref.invalidate(dailyGoalsStatusProvider);
    ref.invalidate(userProfileStreamProvider);
    ref.invalidate(userStreakStreamProvider);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  static Future<bool> syncNow(BuildContext context, WidgetRef ref) async {
    final isTr = context.l10n.isTurkish;
    final messenger = ScaffoldMessenger.of(context);
    final isSignedIn = await ref.read(googleDriveBackupServiceProvider).isSignedIn();
    if (!isSignedIn) {
      messenger.showSnackBar(SnackBar(
        content: Text(isTr
            ? '⚠️ Google Drive hesabınız bağlı değil. Önce Google ile giriş yapın.'
            : '⚠️ Google Drive is not connected. Please sign in first.'),
        backgroundColor: Colors.orange.shade800,
      ));
      return false;
    }
    final success = await CloudSyncEngine.instance.pullAndMerge(ref, force: true);
    if (!success && CloudSyncEngine.instance.isAuthDeniedBlocked) {
      throw const GoogleDriveApiException(
        kind: GoogleDriveErrorKind.insufficientScope,
        statusCode: 403,
      );
    }
    ref.invalidate(hatimStatsProvider);
    ref.invalidate(hatimListStreamProvider);
    ref.invalidate(activeMukabeleHatimProvider);
    ref.invalidate(diamondCountProvider);
    ref.invalidate(goldCountProvider);
    await invalidateAllAfterRestore(ref);
    messenger.showSnackBar(SnackBar(
      content: Text(success
          ? (isTr ? '✅ Cihazlar arası senkronizasyon tamamlandı!' : '✅ Cross-device sync completed!')
          : (isTr ? 'Buluttaki verileriniz güncel.' : 'Cloud data is already up to date.')),
      backgroundColor: const Color(0xFF10B981),
    ));
    return true;
  }

  static Future<void> restoreFromCloud(
    BuildContext context,
    WidgetRef ref, {
    required VoidCallback onReloadStatus,
    required ValueChanged<bool> setProcessing,
  }) async {
    final service = ref.read(googleDriveBackupServiceProvider);
    setProcessing(true);
    try {
      final backups = await service.listCloudBackups();
      setProcessing(false);
      if (!context.mounted) return;
      if (backups.isEmpty) {
        final confirm = await _showDefaultRestoreDialog(context);
        if (confirm != true) return;
        setProcessing(true);
        final count = await service.restoreFromCloud();
        await invalidateAllAfterRestore(ref);
        onReloadStatus();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.l10n.isTurkish
                ? '✅ $count zikir ve ayarlarınız geri yüklendi!'
                : '✅ $count dhikr and settings restored!'),
          ));
        }
        return;
      }
      final selected = await _showBackupPickerSheet(context, backups);
      if (selected == null) return;
      setProcessing(true);
      final count = await service.restoreFromCloud(
          fileId: selected.fileId, revisionId: selected.revisionId);
      await invalidateAllAfterRestore(ref);
      onReloadStatus();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('✅ $count zikir ve verileriniz (${selected.displayName}) geri yüklendi!'),
        ));
      }
    } catch (e) {
      if (context.mounted) {
        final msg = GoogleDriveErrorMapper.formatUserError(
          e,
          isTurkish: context.l10n.isTurkish,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Geri yükleme hatası: $msg')),
        );
      }
    } finally {
      setProcessing(false);
    }
  }

  static Future<bool?> _showDefaultRestoreDialog(BuildContext context) {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(l10n.settingsRestoreFromCloud, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(l10n.isTurkish
            ? 'Google Drive bulutundaki varsayılan yedek dosyası indirilip geri yüklenecektir.'
            : 'The default backup file on Google Drive will be downloaded and restored.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l10n.commonCancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF236B56), foregroundColor: Colors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.settingsRestoreFromCloud),
          ),
        ],
      ),
    );
  }

  static Future<CloudBackupInfo?> _showBackupPickerSheet(
    BuildContext context,
    List<CloudBackupInfo> backups,
  ) {
    return showModalBottomSheet<CloudBackupInfo>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _CloudBackupPickerSheet(backups: backups, l10n: context.l10n),
    );
  }

  static Future<void> restoreFromLocalFile(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    final filePath = result?.files.single.path;
    if (filePath == null) return;
    final count = await ref.read(googleDriveBackupServiceProvider).restoreFromLocalFilePath(filePath);
    await invalidateAllAfterRestore(ref);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.l10n.isTurkish
            ? '✅ $count zikir ve ayarlarınız yerel yedekten geri yüklendi!'
            : '✅ $count dhikr and settings restored from local backup!'),
      ));
    }
  }
}

class _CloudBackupPickerSheet extends StatelessWidget {
  final List<CloudBackupInfo> backups;
  final AppLocalizations l10n;

  const _CloudBackupPickerSheet({required this.backups, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: colors.borderStroke, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text('☁️ ${l10n.translate('Settings_SelectCloudBackup')}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primaryText)),
            const SizedBox(height: 6),
            Text(l10n.translate('Settings_SelectCloudBackupDesc'), style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt)),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: backups.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) => _BackupChoiceTile(item: backups[i], isNewest: i == 0, l10n: l10n, onTap: () => Navigator.of(ctx).pop(backups[i])),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackupChoiceTile extends StatelessWidget {
  final CloudBackupInfo item;
  final bool isNewest;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  const _BackupChoiceTile({required this.item, required this.isNewest, required this.l10n, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dt = item.modifiedTime;
    final dateStr = '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isNewest ? colors.accent : colors.borderStroke, width: isNewest ? 1.5 : 1.0),
        ),
        child: Row(
          children: [
            Text(item.isLocal ? '💾' : (isNewest ? '⭐' : '☁️'), style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.displayName, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
                  const SizedBox(height: 2),
                  Text('📅 $dateStr • 📱 ${item.deviceName}', style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt)),
                  if (item.streakCount != null || item.zikirCount != null)
                    Text('🔥 Seri: ${item.streakCount ?? 0} • 📿 Zikir: ${item.zikirCount ?? 0}', style: TextStyle(fontSize: 11, color: colors.accent, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            Icon(Icons.download_rounded, color: colors.accent, size: 22),
          ],
        ),
      ),
    );
  }
}
