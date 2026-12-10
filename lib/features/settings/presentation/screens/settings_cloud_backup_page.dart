import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/google_drive_backup_provider.dart';
import '../../../../core/services/google_drive_error_mapper.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../widgets/settings_cloud_backup_controller.dart';
import '../widgets/settings_ios_list_kit.dart';

/// Tam sayfa Bulut (Google Drive) & Yerel Yedekleme ayarları ekranı.
class SettingsCloudBackupPage extends ConsumerStatefulWidget {
  const SettingsCloudBackupPage({super.key});

  @override
  ConsumerState<SettingsCloudBackupPage> createState() =>
      _SettingsCloudBackupPageState();
}

class _SettingsCloudBackupPageState
    extends ConsumerState<SettingsCloudBackupPage> {
  CloudBackupViewState _state = const CloudBackupViewState();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final next = await SettingsCloudBackupActions.loadStatus(ref);
    if (mounted) setState(() => _state = next);
  }

  void _setProcessing(bool value) {
    if (mounted) setState(() => _state = _state.copyWith(isProcessing: value));
  }

  Future<void> _handleSignIn(AppLocalizations l10n) async {
    final ok = await SettingsCloudBackupActions.signIn(context, ref);
    if (!ok || !mounted) return;
    await _reload();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.translate('Settings_GoogleDriveConnected'))),
      );
    }
  }

  Future<void> _handleSignOut(AppLocalizations l10n) async {
    await SettingsCloudBackupActions.signOut(ref);
    await _reload();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.translate('Settings_GoogleDriveSignedOut'))),
      );
    }
  }

  void _showCloudErrorSnackBar(
    Object error,
    AppLocalizations l10n, {
    String? prefix,
  }) {
    final isTr = l10n.isTurkish;
    final formatted =
        GoogleDriveErrorMapper.formatUserError(error, isTurkish: isTr);
    final text = (prefix != null && prefix.isNotEmpty)
        ? '$prefix: $formatted'
        : formatted;
    final needsReauth = GoogleDriveErrorMapper.isReauthRequired(error);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: needsReauth ? Colors.orange.shade900 : null,
        duration: Duration(seconds: needsReauth ? 7 : 4),
        action: needsReauth
            ? SnackBarAction(
                label: isTr ? 'Yeniden Bağlan' : 'Reconnect',
                textColor: Colors.white,
                onPressed: () => _handleSignIn(l10n),
              )
            : null,
      ),
    );
  }

  Future<void> _handleBackupToCloud(AppLocalizations l10n) async {
    _setProcessing(true);
    try {
      await ref.read(googleDriveBackupServiceProvider).backupToCloud();
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.translate('Settings_CloudBackupSuccess'))),
        );
      }
    } catch (e) {
      if (mounted) _showCloudErrorSnackBar(e, l10n);
    } finally {
      _setProcessing(false);
    }
  }

  Future<void> _runWithProcessing(
    Future<void> Function() action,
    String errPrefix,
    AppLocalizations l10n,
  ) async {
    _setProcessing(true);
    try {
      await action();
      await _reload();
    } catch (e) {
      if (mounted) _showCloudErrorSnackBar(e, l10n, prefix: errPrefix);
    } finally {
      _setProcessing(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return SettingsDetailScaffold(
      title: l10n.settingsGoogleCloudAccount,
      children: [
        SettingsSectionLabel(title: l10n.settingsGoogleCloudAccount),
        _GoogleCloudSectionCard(
          state: _state,
          colors: colors,
          l10n: l10n,
          onSignIn: () => _handleSignIn(l10n),
          onSignOut: () => _handleSignOut(l10n),
          onToggleAutoCloud: (v) async {
            await ref.read(googleDriveBackupServiceProvider).setAutoBackupEnabled(v);
            if (mounted) setState(() => _state = _state.copyWith(isAutoBackupEnabled: v));
          },
          onSyncNow: () => _runWithProcessing(
              () => SettingsCloudBackupActions.syncNow(context, ref),
              'Eşitleme hatası',
              l10n),
          onBackupToCloud: () => _handleBackupToCloud(l10n),
          onRestoreFromCloud: () => SettingsCloudBackupActions.restoreFromCloud(context, ref, onReloadStatus: _reload, setProcessing: _setProcessing),
        ),
        SettingsSectionLabel(title: '${l10n.settingsLocalDataSection} (.json / .zikirback)'),
        _LocalBackupSectionCard(
          isProcessing: _state.isProcessing,
          isAutoBackupEnabled: _state.isAutoBackupEnabled,
          colors: colors,
          l10n: l10n,
          onToggleAutoLocal: (v) async {
            await ref.read(googleDriveBackupServiceProvider).setAutoBackupEnabled(v);
            if (mounted) setState(() => _state = _state.copyWith(isAutoBackupEnabled: v));
          },
          onExportLocal: () => _runWithProcessing(
              () => ref.read(googleDriveBackupServiceProvider).shareLocalBackupFile(),
              'Dışa aktarma hatası',
              l10n),
          onRestoreLocal: () => _runWithProcessing(
              () => SettingsCloudBackupActions.restoreFromLocalFile(context, ref),
              'Yerel yedek hatası',
              l10n),
        ),
      ],
    );
  }
}

class _GoogleCloudSectionCard extends StatelessWidget {
  final CloudBackupViewState state;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final ValueChanged<bool> onToggleAutoCloud;
  final VoidCallback onSyncNow;
  final VoidCallback onBackupToCloud;
  final VoidCallback onRestoreFromCloud;

  const _GoogleCloudSectionCard({
    required this.state,
    required this.colors,
    required this.l10n,
    required this.onSignIn,
    required this.onSignOut,
    required this.onToggleAutoCloud,
    required this.onSyncNow,
    required this.onBackupToCloud,
    required this.onRestoreFromCloud,
  });

  @override
  Widget build(BuildContext context) {
    if (!state.isGoogleSignedIn) {
      return SettingsGroupedCard(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.settingsGoogleCloudDesc, style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt, height: 1.35)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(side: BorderSide(color: colors.accent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: onSignIn,
              icon: const Text('🔑', style: TextStyle(fontSize: 16)),
              label: Text(l10n.settingsLinkGoogleAccount, style: TextStyle(fontWeight: FontWeight.bold, color: colors.primaryText)),
            ),
          ),
        ],
      );
    }

    return SettingsGroupedCard(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state.googleUserName.isNotEmpty)
                    Text(state.googleUserName, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
                  Text(state.googleUserEmail, style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            TextButton(
              onPressed: onSignOut,
              child: Text(
                l10n.isTurkish ? 'Çıkış' : 'Sign Out',
                style: TextStyle(color: colors.accent, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('${l10n.settingsLastCloudBackup} ${state.lastBackupTime}', style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt)),
        ),
        const Divider(height: 20),
        SettingsSwitchTile(title: l10n.settingsAutoCloudBackup, subtitle: l10n.settingsAutoCloudBackupDesc, value: state.isAutoBackupEnabled, onChanged: onToggleAutoCloud),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 42,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: colors.accent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: state.isProcessing ? null : onSyncNow,
            icon: state.isProcessing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.sync_rounded, size: 18),
            label: Text(l10n.isTurkish ? 'Cihazları Şimdi Eşitle' : 'Sync Devices Now', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: state.isProcessing ? null : onBackupToCloud, child: Text(l10n.settingsBackupToCloud, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: state.isProcessing ? null : onRestoreFromCloud, child: Text(l10n.settingsRestoreFromCloud, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)))),
          ],
        ),
      ],
    );
  }
}

class _LocalBackupSectionCard extends StatelessWidget {
  final bool isProcessing;
  final bool isAutoBackupEnabled;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final ValueChanged<bool> onToggleAutoLocal;
  final VoidCallback onExportLocal;
  final VoidCallback onRestoreLocal;

  const _LocalBackupSectionCard({
    required this.isProcessing,
    required this.isAutoBackupEnabled,
    required this.colors,
    required this.l10n,
    required this.onToggleAutoLocal,
    required this.onExportLocal,
    required this.onRestoreLocal,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsGroupedCard(
      padding: const EdgeInsets.all(14),
      children: [
        SettingsSwitchTile(title: l10n.settingsAutoLocalBackup, subtitle: l10n.settingsAutoLocalBackupDesc, value: isAutoBackupEnabled, onChanged: onToggleAutoLocal),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: OutlinedButton.icon(onPressed: isProcessing ? null : onExportLocal, icon: const Icon(Icons.upload_file_rounded, size: 16), label: Text(l10n.settingsBackupToFile, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: isProcessing ? null : onRestoreLocal, icon: const Icon(Icons.file_open_rounded, size: 16), label: Text(l10n.settingsRestoreFromFile, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
          ],
        ),
      ],
    );
  }
}
