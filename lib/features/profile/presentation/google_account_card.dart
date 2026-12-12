import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/services/kilerce_backup_service.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/google_auth_sync_service.dart';
import '../domain/user_profile_service.dart';
import 'widgets/google_account_card_dialogs.dart';

class GoogleAccountCard extends StatefulWidget {
  const GoogleAccountCard({super.key});

  @override
  State<GoogleAccountCard> createState() => _GoogleAccountCardState();
}

class _GoogleAccountCardState extends State<GoogleAccountCard> {
  bool _isAdvancedExpanded = false;

  @override
  void initState() {
    super.initState();
    GoogleAuthSyncService.instance.addListener(_onServiceUpdate);
    UserProfileService.instance.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    GoogleAuthSyncService.instance.removeListener(_onServiceUpdate);
    UserProfileService.instance.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _showStatusSnack(String message, {bool isError = false, bool floating = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.dangerRed : AppColors.primaryEmerald,
        behavior: floating ? SnackBarBehavior.floating : SnackBarBehavior.fixed,
        shape: floating
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
            : null,
        content: Text(message, style: const TextStyle(color: Colors.white, fontSize: 13)),
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    final result = await GoogleAuthSyncService.instance.signIn();
    if (!mounted || result.isCancelled) return;

    if (!result.isSuccess) {
      _showStatusSnack(result.errorMessage ?? 'Giriş yapılamadı.', isError: true);
      return;
    }

    if (result.cloudBackup != null && result.cloudBackup!.exists) {
      await showGoogleCloudBackupDialog(
        context: context,
        backup: result.cloudBackup!,
        onFeedbackCheck: () {},
        onShowMessage: (msg, err) => _showStatusSnack(msg, isError: err, floating: false),
      );
      return;
    }

    await GoogleAuthSyncService.instance.uploadToCloud();
    _showStatusSnack(
      'Google hesabınız başarıyla bağlandı ve verileriniz buluta yedeklendi!',
    );
  }

  Future<void> _handleManualSync() async {
    final success = await GoogleAuthSyncService.instance.uploadToCloud();
    _showStatusSnack(
      success
          ? 'Tüm rozet ve profil verileri Google Drive ile eşitlendi.'
          : (GoogleAuthSyncService.instance.lastSyncMessage ??
              'Eşitleme sırasında bir hata oluştu.'),
      isError: !success,
    );
  }

  Future<void> _handleOfflineShareBackup() async {
    final backupJson = await KilerceBackupService.exportFullBackupJson();
    await Share.share(
      backupJson,
      subject: 'Kilerce Tam Yedeği (${DateTime.now().toString().substring(0, 10)})',
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = UserProfileService.instance.profile;
    final isSyncing = GoogleAuthSyncService.instance.isSyncing;
    final isConnected = profile.isGoogleConnected;
    final lastBackupText = profile.lastBackupTimestamp != null
        ? DateTime.fromMillisecondsSinceEpoch(profile.lastBackupTimestamp!)
            .toLocal()
            .toString()
            .substring(0, 16)
        : 'Henüz eşitlenmedi';

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isConnected
              ? AppColors.primaryEmerald.withValues(alpha: 0.35)
              : context.cardBorderColor,
          width: isConnected ? 1.5 : 1.0,
        ),
        boxShadow: isConnected
            ? [
                BoxShadow(
                  color: AppColors.primaryEmerald.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isConnected)
            _GoogleDisconnectedPanel(
              isSyncing: isSyncing,
              onSignIn: _handleGoogleSignIn,
            )
          else
            _GoogleConnectedPanel(
              displayName: profile.googleDisplayName ?? profile.displayName,
              email: profile.googleEmail ?? '',
              photoUrl: profile.googlePhotoUrl,
              lastBackupText: lastBackupText,
              isSyncing: isSyncing,
              onManualSync: _handleManualSync,
              onSignOut: () => showGoogleSignOutDialog(
                context: context,
                onSignedOut: (msg) => _showStatusSnack(msg, floating: false),
              ),
            ),
          const SizedBox(height: 10),
          _OfflineBackupExpansionTile(
            initiallyExpanded: _isAdvancedExpanded,
            onExpansionChanged: (v) => setState(() => _isAdvancedExpanded = v),
            onShareBackup: _handleOfflineShareBackup,
            onRestoreBackup: () => showGoogleOfflineRestoreDialog(context),
          ),
        ],
      ),
    );
  }
}

class _GoogleDisconnectedPanel extends StatelessWidget {
  const _GoogleDisconnectedPanel({
    required this.isSyncing,
    required this.onSignIn,
  });

  final bool isSyncing;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryEmerald.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_sync_rounded,
                color: AppColors.primaryMint,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Google Hesabı & Bulut Eşitleme',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Verilerini kaybetmeden cihazlar arası senkronize et',
                    style: TextStyle(color: textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Kazanılan rozetleri, seviyeni ve tarama istatistiklerini Google hesabınla eşitle. Cihaz değiştirsen bile verilerin güvende kalır.',
          style: TextStyle(color: textSecondary, fontSize: 12, height: 1.35),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: isSyncing ? null : onSignIn,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1F1F1F),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFDADCE0)),
              ),
            ),
            child: isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryEmerald,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GoogleLogoIcon(),
                      SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Google ile Giriş Yap',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF3C4043),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _GoogleConnectedPanel extends StatelessWidget {
  const _GoogleConnectedPanel({
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.lastBackupText,
    required this.isSyncing,
    required this.onManualSync,
    required this.onSignOut,
  });

  final String displayName;
  final String email;
  final String? photoUrl;
  final String lastBackupText;
  final bool isSyncing;
  final VoidCallback onManualSync;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final initial = (displayName.isNotEmpty
            ? displayName[0]
            : (email.isNotEmpty ? email[0] : 'G'))
        .toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GoogleProfileHeader(
          displayName: displayName,
          email: email,
          photoUrl: photoUrl,
          initial: initial,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: (context.isDarkMode ? Colors.white : Colors.black)
                .withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.sync_rounded, size: 15, color: AppColors.primaryMint),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Son Senkronizasyon: $lastBackupText',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: context.textPrimaryColor.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _GoogleConnectedActions(
          isSyncing: isSyncing,
          onManualSync: onManualSync,
          onSignOut: onSignOut,
        ),
      ],
    );
  }
}

class _GoogleProfileHeader extends StatelessWidget {
  const _GoogleProfileHeader({
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.initial,
  });

  final String displayName;
  final String email;
  final String? photoUrl;
  final String initial;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primaryEmerald.withValues(alpha: 0.15),
          backgroundImage:
              photoUrl != null && photoUrl!.isNotEmpty ? NetworkImage(photoUrl!) : null,
          child: photoUrl == null || photoUrl!.isEmpty
              ? Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryMint,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      displayName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryEmerald.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Google Bağlı',
                      style: TextStyle(
                        color: AppColors.primaryMint,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                email,
                style: TextStyle(color: context.textSecondaryColor, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GoogleConnectedActions extends StatelessWidget {
  const _GoogleConnectedActions({
    required this.isSyncing,
    required this.onManualSync,
    required this.onSignOut,
  });

  final bool isSyncing;
  final VoidCallback onManualSync;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: ElevatedButton.icon(
            onPressed: isSyncing ? null : onManualSync,
            icon: isSyncing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.cloud_upload_rounded, size: 16),
            label: Text(
              isSyncing ? 'Eşitleniyor...' : 'Şimdi Eşitle',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: OutlinedButton.icon(
            onPressed: isSyncing ? null : onSignOut,
            icon: const Icon(Icons.logout_rounded, size: 14),
            label: const Text('Çıkış', style: TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.dangerRed,
              side: BorderSide(color: AppColors.dangerRed.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}

class _OfflineBackupExpansionTile extends StatelessWidget {
  const _OfflineBackupExpansionTile({
    required this.initiallyExpanded,
    required this.onExpansionChanged,
    required this.onShareBackup,
    required this.onRestoreBackup,
  });

  final bool initiallyExpanded;
  final ValueChanged<bool> onExpansionChanged;
  final VoidCallback onShareBackup;
  final VoidCallback onRestoreBackup;

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    final textPrimary = context.textPrimaryColor;
    final borderColor = context.cardBorderColor;

    return Material(
      color: Colors.transparent,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          initiallyExpanded: initiallyExpanded,
          onExpansionChanged: onExpansionChanged,
          title: Text(
            'Gelişmiş Çevrimdışı Yedekleme (JSON)',
            style: TextStyle(
              fontSize: 11.5,
              color: textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onShareBackup,
                    icon: const Icon(Icons.share_rounded, size: 14),
                    label: const Text(
                      'Paylaş / İndir',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onRestoreBackup,
                    icon: const Icon(Icons.file_upload_outlined, size: 14),
                    label: const Text(
                      'Metinden Yükle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
