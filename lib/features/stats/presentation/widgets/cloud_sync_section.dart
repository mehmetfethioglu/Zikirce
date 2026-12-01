import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../progress/state/progress_controller.dart';
import 'cloud_recovery_sheets.dart';
import 'offline_json_backup_sheet.dart';
import 'recovery_code_dialog.dart';

class CloudSyncSection extends ConsumerStatefulWidget {
  const CloudSyncSection({super.key});

  @override
  ConsumerState<CloudSyncSection> createState() => _CloudSyncSectionState();
}

class _CloudSyncSectionState extends ConsumerState<CloudSyncSection> {
  bool _isSyncing = false;
  bool _isCheckingContent = false;
  bool _isAuthBusy = false;
  CloudAccountStatus _accountStatus = const CloudAccountStatus();

  @override
  void initState() {
    super.initState();
    final accountSvc = ref.read(cloudAccountServiceProvider);
    _accountStatus = accountSvc.cachedStatus;
    if (ref.read(cloudSyncServiceProvider).isEnabled) {
      unawaited(_refreshStatus());
    }
  }

  Future<void> _refreshStatus() async {
    final status =
        await ref.read(cloudAccountServiceProvider).fetchAccountStatus();
    if (!mounted) return;
    setState(() => _accountStatus = status);
  }

  Future<void> _syncNow() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      final cloudSync = ref.read(cloudSyncServiceProvider);
      final progressCtrl = ref.read(progressControllerProvider.notifier);
      final local = ref.read(progressControllerProvider).progress;

      final result = await cloudSync.syncProgress(local);
      if (result.status == CloudSyncStatus.cloudNewer &&
          result.cloudProgressJson != null) {
        await progressCtrl.importProgressJson(
          jsonEncode(result.cloudProgressJson!),
        );
      }

      if (!mounted) return;
      _showMessage(result.message ?? 'Bulut eşitleme tamamlandı');
    } on Exception catch (error) {
      debugPrint('Cloud sync trigger error: $error');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _handleProviderTap(AuthProviderType provider) async {
    if (_isAuthBusy) return;
    final accountSvc = ref.read(cloudAccountServiceProvider);
    if (_accountStatus.isLinked(provider)) {
      final confirm = await _confirmUnlink(provider);
      if (!confirm || !mounted) return;
      setState(() => _isAuthBusy = true);
      final ok = await accountSvc.unlinkProvider(provider);
      if (!mounted) return;
      setState(() {
        _isAuthBusy = false;
        if (ok) _accountStatus = accountSvc.cachedStatus;
      });
      _showMessage(
        ok
            ? '${provider.displayLabel} bağlantısı kaldırıldı.'
            : 'Bağlantı kaldırılamadı.',
      );
      return;
    }

    setState(() => _isAuthBusy = true);
    try {
      final local = ref.read(progressControllerProvider).progress;
      final res = await accountSvc.linkOrRestoreWithOAuth(provider, local);
      if (!mounted) return;
      if (res.status == CloudAuthActionStatus.cancelled) return;
      if (res.status == CloudAuthActionStatus.restored &&
          res.restoredProgressJson != null) {
        await ref
            .read(progressControllerProvider.notifier)
            .importProgressJson(jsonEncode(res.restoredProgressJson!));
        final safeName = (res.restoredNickname ?? '').trim();
        if (safeName.isNotEmpty) {
          ref.read(playerNicknameProvider.notifier).state = safeName;
        }
      }
      setState(() => _accountStatus = accountSvc.cachedStatus);
      if (res.message != null) _showMessage(res.message!);
    } finally {
      if (mounted) setState(() => _isAuthBusy = false);
    }
  }

  Future<bool> _confirmUnlink(AuthProviderType provider) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${provider.displayLabel} Bağlantısını Kes'),
        content: const Text(
          'Bu cihazdaki verilerin korunur; ancak yeni kurulumda bu hesapla otomatik geri yükleme yapılmaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Bağlantıyı Kes'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _generateRecoveryCode() async {
    if (_isAuthBusy) return;
    setState(() => _isAuthBusy = true);
    try {
      final local = ref.read(progressControllerProvider).progress;
      final res = await ref
          .read(cloudAccountServiceProvider)
          .generateRecoveryCode(local);
      if (!mounted) return;
      setState(
        () => _accountStatus = ref.read(cloudAccountServiceProvider).cachedStatus,
      );
      if (res.isSuccess) {
        await showRecoveryCodeDialog(context, res.recoveryCode!);
      } else {
        _showMessage(res.message ?? 'Kurtarma kodu üretilemedi.');
      }
    } finally {
      if (mounted) setState(() => _isAuthBusy = false);
    }
  }

  Future<void> _openRestoreSheet() async {
    final restored = await showRestoreAccountSheet(context);
    if (!mounted || !restored) return;
    await _refreshStatus();
  }

  Future<void> _checkCorpusUpdate() async {
    if (_isCheckingContent) return;
    setState(() => _isCheckingContent = true);
    try {
      final contentSync = ref.read(contentSyncServiceProvider);
      final levelRepo = ref.read(levelRepositoryProvider);
      final result = await contentSync.checkForUpdate(force: true);
      if (result.status == CorpusUpdateStatus.updated) {
        await levelRepo.reloadFromCache();
      }
      if (!mounted) return;
      _showMessage(result.message ?? 'Külliyat sürümü: v${result.activeVersion}');
    } on Exception catch (error) {
      debugPrint('Corpus update check error: $error');
    } finally {
      if (mounted) setState(() => _isCheckingContent = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatSyncSubtitle(DateTime? dt) {
    if (dt == null) return 'Otomatik yedekleme açık • Henüz eşitlenmedi';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return 'Otomatik yedekleme açık • ${dt.day}.${dt.month}.${dt.year} $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final cloudSync = ref.watch(cloudSyncServiceProvider);
    final accountSvc = ref.watch(cloudAccountServiceProvider);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final showGoogle = accountSvc.supportsOAuthProvider(AuthProviderType.google);
    final showApple = accountSvc.supportsOAuthProvider(AuthProviderType.apple);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hesap & Bulut Yedeği', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        GameTactileCard(
          padding: EdgeInsets.zero,
          borderRadius: 16,
          elevationDepth: 2,
          child: Column(
            children: [
              if (showGoogle) ...[
                _ProviderLinkTile(
                  provider: AuthProviderType.google,
                  icon: Icons.account_circle_outlined,
                  status: _accountStatus,
                  busy: _isAuthBusy,
                  onTap: () => _handleProviderTap(AuthProviderType.google),
                ),
                Divider(color: palette.border, height: 1),
              ],
              if (showApple) ...[
                _ProviderLinkTile(
                  provider: AuthProviderType.apple,
                  icon: Icons.apple,
                  status: _accountStatus,
                  busy: _isAuthBusy,
                  onTap: () => _handleProviderTap(AuthProviderType.apple),
                ),
                Divider(color: palette.border, height: 1),
              ],
              ListTile(
                leading: Icon(Icons.cloud_sync_outlined, color: palette.accent),
                title: const Text('Bulut Yedeği'),
                subtitle: Text(_formatSyncSubtitle(cloudSync.lastSyncedAt)),
                trailing: TextButton(
                  onPressed: _isSyncing ? null : _syncNow,
                  child: Text(_isSyncing ? 'Eşitleniyor...' : 'Şimdi Eşitle'),
                ),
              ),
              Divider(color: palette.border, height: 1),
              ListTile(
                leading: Icon(Icons.vpn_key_outlined, color: palette.accent),
                title: const Text('Kurtarma Kodu'),
                subtitle: Text(
                  _accountStatus.hasRecoveryCode
                      ? 'Aktif kod mevcut • İstediğinde yenile'
                      : 'Şifresiz geri yükleme kodu oluştur',
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: _isAuthBusy ? null : _generateRecoveryCode,
                      child: Text(
                        _accountStatus.hasRecoveryCode ? 'Yenile' : 'Kod Oluştur',
                      ),
                    ),
                    TextButton(
                      onPressed: _isAuthBusy ? null : _openRestoreSheet,
                      child: const Text('Geri Yükle'),
                    ),
                  ],
                ),
              ),
              Divider(color: palette.border, height: 1),
              ListTile(
                leading: Icon(Icons.data_object_rounded, color: palette.inkMuted),
                title: const Text('Çevrimdışı Yedek (JSON)'),
                subtitle: const Text('Dışa / İçe Aktar'),
                trailing: Icon(Icons.chevron_right_rounded, color: palette.inkMuted),
                onTap: () => showOfflineJsonBackupSheet(context),
              ),
              Divider(color: palette.border, height: 1),
              ListTile(
                leading: Icon(Icons.auto_stories_outlined, color: palette.warm),
                title: Text('Vecize Külliyatı (v${levelRepo.corpusVersion})'),
                subtitle: Text('${levelRepo.levels.length} vecize çevrimdışı hazır'),
                trailing: TextButton(
                  onPressed: _isCheckingContent ? null : _checkCorpusUpdate,
                  child: Text(_isCheckingContent ? 'Bakılıyor...' : 'Güncelle'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProviderLinkTile extends StatelessWidget {
  const _ProviderLinkTile({
    required this.provider,
    required this.icon,
    required this.status,
    required this.busy,
    required this.onTap,
  });

  final AuthProviderType provider;
  final IconData icon;
  final CloudAccountStatus status;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final linked = status.isLinked(provider);
    final hint = status.hintFor(provider);

    return ListTile(
      leading: Icon(icon, color: linked ? palette.accent : palette.inkMuted),
      title: Text('${provider.displayLabel} Hesabı'),
      subtitle: Text(
        linked
            ? (hint != null && hint.isNotEmpty
                ? 'Bağlı: $hint'
                : 'Otomatik yedekleme bağlı')
            : 'Yeni cihazda otomatik geri yükleme için bağla',
      ),
      trailing: TextButton(
        onPressed: busy ? null : onTap,
        child: Text(linked ? 'Bağlı' : 'Bağla'),
      ),
    );
  }
}
