import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/services/google_drive_sync_service.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/auto_cloud_sync_interval_control.dart';
import '../widgets/branch_inbox_sync_section.dart';
import '../widgets/cloud_backup_quick_card.dart';
import '../widgets/cloud_encryption_key_section.dart';
import '../widgets/cloud_oauth_settings_section.dart';
import '../widgets/cloud_profile_slots_section.dart';
import '../widgets/cloud_restore_dialog.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';

export '../widgets/cloud_backup_quick_card.dart';
export '../widgets/cloud_restore_dialog.dart';

String _formatDateTimeShort(DateTime? dt) {
  if (dt == null) return '-';
  final d = dt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Google OAuth 2.0, Buluta Yedekle, Buluttan Yükle, Otomatik Yedekleme ve Çoklu Profil Merkezi.
Future<void> showCloudBackupCenterDialog(
  BuildContext context,
  WidgetRef ref, {
  Future<String?> Function()? onPickFolder,
}) {
  CloudBackupQuickCard.defaultOpenCenter ??= showCloudBackupCenterDialog;
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => _CloudBackupCenterPage(onPickFolder: onPickFolder),
    ),
  );
}

class _CloudBackupCenterPage extends ConsumerStatefulWidget {
  final Future<String?> Function()? onPickFolder;

  const _CloudBackupCenterPage({this.onPickFolder});

  @override
  ConsumerState<_CloudBackupCenterPage> createState() =>
      _CloudBackupCenterPageState();
}

class _CloudBackupCenterPageState
    extends ConsumerState<_CloudBackupCenterPage> {
  late final TextEditingController _gmailCtrl;
  late final TextEditingController _folderCtrl;
  late final TextEditingController _tokenCtrl;
  late final TextEditingController _clientIdCtrl;
  late final TextEditingController _clientSecretCtrl;
  late final TextEditingController _profileIdCtrl;
  late final TextEditingController _profileLabelCtrl;
  late final TextEditingController _workspaceKeyCtrl;
  late final TextEditingController _passphraseCtrl;

  bool _isConnecting = false;
  bool _isScanningProfiles = false;
  bool _isPullingInboxes = false;
  int? _selectedBridgeBranchId;
  CloudEncryptionKeyMode _encryptionMode = CloudEncryptionKeyMode.accountAuto;
  String? _statusFeedback;
  bool _isFeedbackSuccess = false;
  late final bool _isNativeGoogleAuth;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(pdksDashboardProvider).companySettings;
    final defaultFolder = settings.syncFolderPath.trim().isEmpty
        ? GoogleDriveSyncService.detectDefaultGoogleDrivePath()
        : settings.syncFolderPath.trim();
    _gmailCtrl = TextEditingController(text: settings.syncGmailAccount);
    _folderCtrl = TextEditingController(text: defaultFolder);
    _tokenCtrl = TextEditingController();
    _clientIdCtrl = TextEditingController();
    _clientSecretCtrl = TextEditingController();
    _profileIdCtrl = TextEditingController(text: settings.cloudProfileId);
    _profileLabelCtrl = TextEditingController(text: settings.cloudProfileLabel);
    _workspaceKeyCtrl = TextEditingController();
    _passphraseCtrl = TextEditingController();
    _isNativeGoogleAuth = ref.read(googleAuthAdapterProvider).isNativePlatform;
    _loadAsyncDefaults();
  }

  Future<void> _loadAsyncDefaults() async {
    final syncSvc = ref.read(googleDriveSyncServiceProvider);
    try {
      final clientId = await syncSvc.getSavedOAuthClientId();
      if (mounted && clientId.isNotEmpty && _clientIdCtrl.text.isEmpty) {
        _clientIdCtrl.text = clientId;
      }
      final clientSecret = await syncSvc.getSavedOAuthClientSecret();
      if (mounted &&
          clientSecret.isNotEmpty &&
          _clientSecretCtrl.text.isEmpty) {
        _clientSecretCtrl.text = clientSecret;
      }
      final workspaceKey = await syncSvc.getWorkspaceKey();
      if (mounted &&
          workspaceKey.isNotEmpty &&
          _workspaceKeyCtrl.text.isEmpty) {
        _workspaceKeyCtrl.text = workspaceKey;
      }
      final mode = await syncSvc.getCloudEncryptionKeyMode();
      if (mounted) {
        setState(() => _encryptionMode = mode);
      }
    } catch (e) {
      debugPrint('CloudBackupCenterDialog: _loadAsyncDefaults hata: $e');
    }
  }

  @override
  void dispose() {
    _gmailCtrl.dispose();
    _folderCtrl.dispose();
    _tokenCtrl.dispose();
    _clientIdCtrl.dispose();
    _clientSecretCtrl.dispose();
    _profileIdCtrl.dispose();
    _profileLabelCtrl.dispose();
    _workspaceKeyCtrl.dispose();
    _passphraseCtrl.dispose();
    super.dispose();
  }

  Future<void> _startBrowserOAuthFlow() async {
    setState(() {
      _isConnecting = true;
      _statusFeedback = _isNativeGoogleAuth
          ? 'Google oturum açma ekranı açıldı. Lütfen hesabınızı seçip Drive erişimini onaylayın...'
          : 'Edge tarayıcısında Google OAuth 2.0 giriş sayfası açıldı. Lütfen tarayıcıda Google hesabınızla yetkilendirmeyi tamamlayın...';
      _isFeedbackSuccess = false;
    });
    try {
      final res = await ref
          .read(pdksDashboardProvider.notifier)
          .signInWithGoogleViaBrowser(
            emailHint: _gmailCtrl.text.trim(),
            customClientId: _clientIdCtrl.text.trim(),
            customClientSecret: _clientSecretCtrl.text.trim(),
            syncFolderPath: _folderCtrl.text.trim(),
          );
      if (!mounted) return;
      final state = ref.read(pdksDashboardProvider);
      if (state.companySettings.syncGmailAccount.isNotEmpty) {
        _gmailCtrl.text = state.companySettings.syncGmailAccount;
      }
      setState(() {
        _isFeedbackSuccess = res.success && state.syncStatus.isTrulySynced;
        _statusFeedback = res.success
            ? '✓ ${res.message} • ${state.syncStatus.message}'
            : '⚠️ ${res.message}';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFeedbackSuccess = false;
          _statusFeedback = '❌ Google OAuth giriş hatası: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _verifyAndSaveSettings({bool syncAfterVerify = false}) async {
    final targetEmail = _gmailCtrl.text.trim();
    final resolvedEmail = targetEmail.isEmpty
        ? ''
        : (targetEmail.contains('@') ? targetEmail : '$targetEmail@gmail.com');
    if (resolvedEmail.isNotEmpty) _gmailCtrl.text = resolvedEmail;
    setState(() {
      _isConnecting = true;
      _statusFeedback = null;
    });
    try {
      final res =
          await ref.read(pdksDashboardProvider.notifier).saveGmailSyncAccount(
                gmailAccount: resolvedEmail,
                syncFolderPath: _folderCtrl.text.trim(),
                accessToken: _tokenCtrl.text.trim().isEmpty
                    ? null
                    : _tokenCtrl.text.trim(),
                syncAfterVerify: syncAfterVerify,
              );
      if (!mounted) return;
      final updatedEmail =
          ref.read(pdksDashboardProvider).companySettings.syncGmailAccount;
      if (updatedEmail.isNotEmpty) _gmailCtrl.text = updatedEmail;
      setState(() {
        _isFeedbackSuccess = res.isTrulySynced;
        if (res.isTrulySynced) {
          _statusFeedback = syncAfterVerify
              ? '✓ Doğrulandı ve Eşitlendi: ${res.message}'
              : '✓ Doğrulandı ve Kaydedildi: ${res.message}';
        } else if (res.stage == DriveSyncStage.error) {
          _statusFeedback = '❌ Doğrulama Hatası: ${res.message}';
        } else {
          _statusFeedback =
              '⚠️ Tek başına e-posta yazmak Google hesabına giriş yapmaz! '
              '${res.message} '
              'Gerçek bulut eşitlemesi için yukarıdaki "Tarayıcıda Google ile Giriş Yap (OAuth 2.0)" butonunu kullanın veya Google Drive klasör yolunu seçin.';
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFeedbackSuccess = false;
          _statusFeedback = '❌ Doğrulama Hatası: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _runBackupNow() async {
    setState(() => _statusFeedback = null);
    final res =
        await ref.read(pdksDashboardProvider.notifier).backupToCloudNow();
    if (!mounted) return;
    setState(() {
      _isFeedbackSuccess = res.stage != DriveSyncStage.error;
      _statusFeedback = res.message;
    });
  }

  Future<void> _runTwoWaySync() async {
    await ref.read(pdksDashboardProvider.notifier).syncWithGoogleDriveNow();
    if (!mounted) return;
    final st = ref.read(pdksDashboardProvider).syncStatus;
    setState(() {
      _isFeedbackSuccess = st.stage != DriveSyncStage.error;
      _statusFeedback = st.message;
    });
  }

  Future<void> _openRestoreFlow({String? targetProfile}) async {
    final summary = await showCloudRestoreDialog(
      context,
      ref,
      initialProfileId: targetProfile,
    );
    if (summary != null && mounted) {
      final refreshed = ref.read(pdksDashboardProvider).companySettings;
      _profileIdCtrl.text = refreshed.cloudProfileId;
      _profileLabelCtrl.text = refreshed.cloudProfileLabel;
      setState(() {
        _isFeedbackSuccess = true;
        _statusFeedback =
            '✓ Geri yüklendi (${summary.mode.label}): ${summary.toTurkishSummary()}';
      });
    }
  }

  Future<void> _saveProfile() async {
    final normId =
        GoogleDriveSyncService.normalizeCloudProfileId(_profileIdCtrl.text);
    _profileIdCtrl.text = normId;
    await ref.read(pdksDashboardProvider.notifier).updateCloudBackupSettings(
          cloudProfileId: normId,
          cloudProfileLabel: _profileLabelCtrl.text.trim(),
        );
    if (!mounted) return;
    setState(() {
      _isFeedbackSuccess = true;
      _statusFeedback =
          '✓ Aktif bulut profili "$normId" (${GoogleDriveSyncService.backupFileNameForProfile(normId)}) olarak kaydedildi.';
    });
  }

  Future<void> _scanProfiles() async {
    setState(() => _isScanningProfiles = true);
    final list = await ref
        .read(pdksDashboardProvider.notifier)
        .refreshAvailableCloudBackups();
    if (!mounted) return;
    setState(() {
      _isScanningProfiles = false;
      _isFeedbackSuccess = true;
      _statusFeedback = list.isEmpty
          ? 'Tarama tamamlandı: Kayıtlı bulut profili bulunamadı.'
          : '✓ ${list.length} adet yedek profili bulundu.';
    });
  }

  Future<void> _pullBranchInboxes() async {
    setState(() => _isPullingInboxes = true);
    try {
      final res = await ref
          .read(pdksDashboardProvider.notifier)
          .pullBranchInboxesNow(force: true);
      if (!mounted) return;
      setState(() {
        _isFeedbackSuccess = res.warnings.isEmpty;
        if (res.devices.isEmpty && res.warnings.isEmpty) {
          _statusFeedback =
              'Google Drive\'da henüz şube cihaz kutusu (hasibu_branch_inbox_*.enc) bulunamadı.';
        } else if (res.warnings.isNotEmpty) {
          _statusFeedback =
              '⚠️ ${res.devices.length} şube kutusu (${res.totalNewLogsInserted} yeni kayıt) • Uyarı: ${res.warnings.join(' | ')}';
        } else {
          _statusFeedback =
              '✓ ${res.devices.length} şube cihaz kutusu eşlendi (${res.totalNewLogsInserted} yeni hareket, ${res.totalLogsRead} toplam kayıt).';
        }
      });
    } finally {
      if (mounted) setState(() => _isPullingInboxes = false);
    }
  }

  Future<void> _handleEncryptionModeChanged(CloudEncryptionKeyMode mode) async {
    final notifier = ref.read(pdksDashboardProvider.notifier);
    if (mode == CloudEncryptionKeyMode.accountAuto) {
      await notifier.useAutomaticCloudEncryption();
      final resolvedKey = await notifier.getCloudWorkspaceKey();
      if (!mounted) return;
      setState(() {
        _encryptionMode = mode;
        _workspaceKeyCtrl.text = resolvedKey;
        _isFeedbackSuccess = true;
        _statusFeedback =
            '✓ Otomatik Google Hesabı şifrelemesi seçildi. Mevcut cihazlarda aktif etmek için bir kez "Buluta Yedekle" butonuna basın.';
      });
    } else {
      setState(() => _encryptionMode = mode);
    }
  }

  Future<void> _savePassphrase() async {
    final cleanPass = _passphraseCtrl.text.trim();
    if (cleanPass.isEmpty) return;
    final notifier = ref.read(pdksDashboardProvider.notifier);
    await notifier.setCloudEncryptionPassphrase(cleanPass);
    final derived = await notifier.getCloudWorkspaceKey();
    if (!mounted) return;
    setState(() {
      _workspaceKeyCtrl.text = derived;
      _isFeedbackSuccess = true;
      _statusFeedback =
          '✓ Ortak Bulut Şifreleme Parolası kaydedildi. Buluta yeni parola ile yazmak için "Buluta Yedekle" butonuna basın.';
    });
  }

  Future<void> _updateWorkspaceKey() async {
    final cleanKey = _workspaceKeyCtrl.text.trim();
    if (cleanKey.isEmpty) return;
    await ref
        .read(pdksDashboardProvider.notifier)
        .updateCloudWorkspaceKey(cleanKey);
    if (!mounted) return;
    setState(() {
      _encryptionMode = CloudEncryptionKeyMode.customPassphrase;
      _isFeedbackSuccess = true;
      _statusFeedback = '✓ Çalışma Alanı Şifreleme Anahtarı güncellendi.';
    });
  }

  Future<void> _disconnect() async {
    await ref
        .read(pdksDashboardProvider.notifier)
        .disconnectGmailSyncAccount();
    if (!mounted) return;
    setState(() {
      _gmailCtrl.clear();
      _tokenCtrl.clear();
      _isFeedbackSuccess = false;
      _statusFeedback = 'Google hesap bağlantısı ve OAuth anahtarı kaldırıldı.';
    });
  }

  Future<void> _copyBranchConfigJson(Branch branch) async {
    final json = await ref
        .read(pdksDashboardProvider.notifier)
        .buildBranchBridgeConfigJson(branch);
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    setState(() {
      _isFeedbackSuccess = true;
      _statusFeedback =
          '✓ ${branch.name} şube köprüsü ayar JSON\'u panoya kopyalandı. Şube terazisinde config.json olarak kaydedebilir veya --import-config ile aktarabilirsiniz.';
    });
  }

  Future<void> _copyWorkspaceKey() async {
    await Clipboard.setData(ClipboardData(text: _workspaceKeyCtrl.text.trim()));
    if (!mounted) return;
    setState(() {
      _isFeedbackSuccess = true;
      _statusFeedback = '✓ Şifreleme anahtarı panoya kopyalandı.';
    });
  }

  Future<void> _pickFolder() async {
    final picked = await widget.onPickFolder?.call();
    if (picked != null && mounted) {
      setState(() => _folderCtrl.text = picked);
    }
  }

  Future<void> _openSyncFolder() async {
    final opened = await ref
        .read(pdksDashboardProvider.notifier)
        .openCloudSyncFolder(_folderCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _statusFeedback = 'Yedek klasörü Windows Gezgini\'nde açıldı: $opened';
    });
  }

  Future<void> _verifyAndClose() async {
    await _verifyAndSaveSettings(syncAfterVerify: false);
    if (mounted && ref.read(pdksDashboardProvider).syncStatus.isTrulySynced) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final liveState = ref.watch(pdksDashboardProvider);
    final settings = liveState.companySettings;
    final isBusy = _isConnecting || liveState.isCloudBusy;
    final notifier = ref.read(pdksDashboardProvider.notifier);

    return HasibuFullPageScaffold(
      maxWidth: 840,
      useCloseIcon: true,
      guideTopicId: HasibuGuideTopicId.settingsCloud,
      title: Row(
        children: [
          const Icon(Icons.cloud_sync_rounded, color: Color(0xFF10B981)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Google OAuth 2.0 & Drive Veri Eşitleme Merkezi',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: pal.textPrimary),
            ),
          ),
        ],
      ),
      bottomBar: _CenterBottomBar(isBusy: isBusy, onVerifyAndSave: _verifyAndClose),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pal.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CloudConnectionStatusCard(
                pal: pal, syncStatus: liveState.syncStatus, settings: settings, isBusy: isBusy, onDisconnect: _disconnect,
              ),
              const SizedBox(height: 12),
              _CloudQuickActionsRow(
                isBusy: isBusy, onBackupNow: _runBackupNow, onRestoreNow: () => _openRestoreFlow(), onTwoWaySync: _runTwoWaySync,
              ),
              const SizedBox(height: 12),
              _AutoBackupCard(
                pal: pal,
                settings: settings,
                onToggleEnabled: (v) => notifier.updateCloudBackupSettings(autoCloudBackupEnabled: v),
                onIntervalChanged: (v) => notifier.updateCloudBackupSettings(autoCloudBackupMinutes: v),
                onToggleSyncOnChange: (v) => notifier.updateCloudBackupSettings(autoCloudBackupOnChange: v),
              ),
              const SizedBox(height: 12),
              CloudProfileSlotsSection(
                pal: pal, profileIdCtrl: _profileIdCtrl, profileLabelCtrl: _profileLabelCtrl,
                activeProfileId: settings.cloudProfileId, availableBackups: liveState.availableCloudBackups,
                isBusy: isBusy, isScanningProfiles: _isScanningProfiles, onSaveProfile: _saveProfile, onScanProfiles: _scanProfiles,
                onSelectProfile: (id) async {
                  _profileIdCtrl.text = id;
                  await notifier.updateCloudBackupSettings(cloudProfileId: id);
                },
                onRestoreProfile: (id) => _openRestoreFlow(targetProfile: id),
              ),
              const SizedBox(height: 10),
              BranchInboxSyncSection(
                pal: pal, branches: liveState.branches, inboxStatuses: liveState.branchInboxStatuses,
                selectedBranchId: _selectedBridgeBranchId, isBusy: isBusy, isPulling: _isPullingInboxes,
                onBranchChanged: (v) => setState(() => _selectedBridgeBranchId = v),
                onPullInboxes: _pullBranchInboxes, onCopyConfigJson: _copyBranchConfigJson,
              ),
              const SizedBox(height: 10),
              CloudEncryptionKeySection(
                pal: pal, encryptionMode: _encryptionMode, passphraseCtrl: _passphraseCtrl,
                workspaceKeyCtrl: _workspaceKeyCtrl, isBusy: isBusy, onModeChanged: _handleEncryptionModeChanged,
                onSavePassphrase: _savePassphrase, onResolveWorkspaceKey: notifier.getCloudWorkspaceKey,
                onCopyWorkspaceKey: _copyWorkspaceKey, onUpdateWorkspaceKey: _updateWorkspaceKey,
              ),
              const SizedBox(height: 8),
              CloudOAuthSettingsSection(
                pal: pal, gmailCtrl: _gmailCtrl, folderCtrl: _folderCtrl, clientIdCtrl: _clientIdCtrl,
                clientSecretCtrl: _clientSecretCtrl, tokenCtrl: _tokenCtrl, isNativeGoogleAuth: _isNativeGoogleAuth,
                isConnecting: _isConnecting, isBusy: isBusy, onStartBrowserOAuth: _startBrowserOAuthFlow,
                onPickFolder: widget.onPickFolder == null ? null : _pickFolder,
                onOpenSyncFolder: _openSyncFolder, onVerifyAndSyncNow: () => _verifyAndSaveSettings(syncAfterVerify: true),
                statusFeedback: _statusFeedback, isFeedbackSuccess: _isFeedbackSuccess,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterBottomBar extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onVerifyAndSave;

  const _CenterBottomBar({
    required this.isBusy,
    required this.onVerifyAndSave,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
        FilledButton.icon(
          key: const ValueKey('btn_verify_and_save_cloud'),
          onPressed: isBusy ? null : onVerifyAndSave,
          icon: const Icon(Icons.cloud_done_rounded, size: 18),
          label: const Text('Doğrula & Kaydet'),
        ),
      ],
    );
  }
}

class _CloudConnectionStatusCard extends StatelessWidget {
  final HasibuPalette pal;
  final DriveSyncStatus syncStatus;
  final CompanySettings settings;
  final bool isBusy;
  final Future<void> Function() onDisconnect;

  const _CloudConnectionStatusCard({
    required this.pal,
    required this.syncStatus,
    required this.settings,
    required this.isBusy,
    required this.onDisconnect,
  });

  @override
  Widget build(BuildContext context) {
    final connectedEmail = settings.syncGmailAccount.trim();
    final isTrulySynced = syncStatus.isTrulySynced;
    final isSyncingStage = syncStatus.stage == DriveSyncStage.syncing;
    final statusColor = isSyncingStage
        ? const Color(0xFF0284C7)
        : (isTrulySynced
            ? const Color(0xFF10B981)
            : (syncStatus.stage == DriveSyncStage.error
                ? const Color(0xFFEF4444)
                : const Color(0xFFF59E0B)));

    final headline = isSyncingStage
        ? (connectedEmail.isNotEmpty
            ? 'Doğrulanıyor / Eşitleniyor ($connectedEmail)...'
            : 'Google OAuth 2.0 & Drive Doğrulanıyor / Eşitleniyor...')
        : (isTrulySynced
            ? (syncStatus.isCloudApiVerified
                ? 'Doğrulanmış Google OAuth 2.0 Hesabı: ${connectedEmail.isEmpty ? "Aktif" : connectedEmail}'
                : 'Google Drive Masaüstü Klasörü Aktif: ${connectedEmail.isEmpty ? "Yerel Drive" : connectedEmail}')
            : (connectedEmail.isNotEmpty
                ? 'E-Posta Kayıtlı ($connectedEmail) • OAuth 2.0 / Drive Doğrulanmadı'
                : 'Henüz Doğrulanmış Google Bağlantısı Yok'));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isSyncingStage)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: statusColor,
                  ),
                )
              else
                Icon(
                  isTrulySynced
                      ? Icons.verified_rounded
                      : (syncStatus.stage == DriveSyncStage.error
                          ? Icons.error_outline_rounded
                          : Icons.warning_amber_rounded),
                  color: statusColor,
                  size: 20,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  headline,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: pal.textPrimary,
                  ),
                ),
              ),
              if (connectedEmail.isNotEmpty || isTrulySynced)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: const Color(0xFFEF4444),
                  ),
                  onPressed: isBusy ? null : onDisconnect,
                  icon: const Icon(Icons.link_off_rounded, size: 15),
                  label: const Text(
                    'Bağlantıyı Kes',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Aktif Kasa Profili: ${settings.cloudProfileLabel} (${settings.cloudProfileId}) • Son İşlem: ${_formatDateTimeShort(syncStatus.lastSyncTime)}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: pal.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            syncStatus.message,
            style: TextStyle(fontSize: 12, color: pal.textSecondary),
          ),
          if (syncStatus.syncedFilePath.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.insert_drive_file_outlined,
                  size: 14,
                  color: Color(0xFF0284C7),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Yedek Dosyası: ${syncStatus.syncedFilePath} (${(syncStatus.syncedBytes / 1024).toStringAsFixed(1)} KB)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: pal.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CloudQuickActionsRow extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onBackupNow;
  final VoidCallback onRestoreNow;
  final VoidCallback onTwoWaySync;

  const _CloudQuickActionsRow({
    required this.isBusy,
    required this.onBackupNow,
    required this.onRestoreNow,
    required this.onTwoWaySync,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          key: const ValueKey('btn_cloud_backup_now'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: Colors.white,
          ),
          onPressed: isBusy ? null : onBackupNow,
          icon: const Icon(Icons.cloud_upload_rounded, size: 17),
          label: const Text('Buluta Yedekle'),
        ),
        FilledButton.tonalIcon(
          key: const ValueKey('btn_cloud_restore_now'),
          onPressed: isBusy ? null : onRestoreNow,
          icon: const Icon(Icons.cloud_download_rounded, size: 17),
          label: const Text('Buluttan Yükle'),
        ),
        OutlinedButton.icon(
          key: const ValueKey('btn_cloud_two_way_sync'),
          onPressed: isBusy ? null : onTwoWaySync,
          icon: const Icon(Icons.sync_rounded, size: 17),
          label: const Text('Çift Yönlü Eşitle'),
        ),
      ],
    );
  }
}

class _AutoBackupCard extends StatelessWidget {
  final HasibuPalette pal;
  final CompanySettings settings;
  final ValueChanged<bool> onToggleEnabled;
  final ValueChanged<int> onIntervalChanged;
  final ValueChanged<bool> onToggleSyncOnChange;

  const _AutoBackupCard({
    required this.pal,
    required this.settings,
    required this.onToggleEnabled,
    required this.onIntervalChanged,
    required this.onToggleSyncOnChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: AutoCloudSyncCenterControls(
          enabled: settings.autoCloudBackupEnabled,
          minutes: settings.autoCloudBackupMinutes,
          syncOnChange: settings.autoCloudBackupOnChange,
          onToggleEnabled: onToggleEnabled,
          onIntervalChanged: onIntervalChanged,
          onToggleSyncOnChange: onToggleSyncOnChange,
        ),
      ),
    );
  }
}
