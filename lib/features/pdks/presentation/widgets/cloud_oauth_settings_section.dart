import 'dart:io';

import 'package:flutter/material.dart';

import 'hasibu_theme_palette.dart';

/// Google OAuth 2.0 giriş butonu, Gmail/Drive klasör yolları, OAuth istemci alanları ve durum bandı.
class CloudOAuthSettingsSection extends StatelessWidget {
  final HasibuPalette pal;
  final TextEditingController gmailCtrl;
  final TextEditingController folderCtrl;
  final TextEditingController clientIdCtrl;
  final TextEditingController clientSecretCtrl;
  final TextEditingController tokenCtrl;
  final bool isNativeGoogleAuth;
  final bool isConnecting;
  final bool isBusy;
  final Future<void> Function() onStartBrowserOAuth;
  final VoidCallback? onPickFolder;
  final Future<void> Function() onOpenSyncFolder;
  final Future<void> Function() onVerifyAndSyncNow;
  final String? statusFeedback;
  final bool isFeedbackSuccess;

  const CloudOAuthSettingsSection({
    super.key,
    required this.pal,
    required this.gmailCtrl,
    required this.folderCtrl,
    required this.clientIdCtrl,
    required this.clientSecretCtrl,
    required this.tokenCtrl,
    required this.isNativeGoogleAuth,
    required this.isConnecting,
    required this.isBusy,
    required this.onStartBrowserOAuth,
    required this.onPickFolder,
    required this.onOpenSyncFolder,
    required this.onVerifyAndSyncNow,
    required this.statusFeedback,
    required this.isFeedbackSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GoogleBrowserOAuthButton(
          isNativeGoogleAuth: isNativeGoogleAuth,
          isConnecting: isConnecting,
          isBusy: isBusy,
          onPressed: onStartBrowserOAuth,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('gmail_account_input_field'),
          controller: gmailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Google (Gmail) E-Posta Adresi',
            hintText: 'ornek.isletme@gmail.com',
            prefixIcon: Icon(Icons.alternate_email_rounded),
          ),
        ),
        const SizedBox(height: 10),
        _DriveFolderField(
          folderCtrl: folderCtrl,
          onPickFolder: onPickFolder,
          onOpenSyncFolder: onOpenSyncFolder,
        ),
        if (!isNativeGoogleAuth) ...[
          const SizedBox(height: 10),
          _OAuthClientCredentialsRow(
            clientIdCtrl: clientIdCtrl,
            clientSecretCtrl: clientSecretCtrl,
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: tokenCtrl,
          obscureText: false,
          decoration: const InputDecoration(
            labelText: 'Google OAuth 2.0 Erişim Anahtarı (Bearer ya29...)',
            hintText:
                'Doğrudan Google Drive API doğrulaması için ya29.a0...',
            prefixIcon: Icon(Icons.vpn_key_outlined),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.tonal(
          key: const ValueKey('google_quick_connect_button'),
          onPressed: isBusy ? null : onVerifyAndSyncNow,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isConnecting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.fact_check_rounded, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isConnecting
                      ? 'Doğrulanıyor ve Eşitleniyor...'
                      : 'Anahtarı / Drive Klasörünü Doğrula & Şimdi Eşitle',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        if (statusFeedback != null) ...[
          const SizedBox(height: 10),
          _CloudStatusFeedbackBanner(
            message: statusFeedback!,
            isSuccess: isFeedbackSuccess,
          ),
        ],
      ],
    );
  }
}

class _GoogleBrowserOAuthButton extends StatelessWidget {
  final bool isNativeGoogleAuth;
  final bool isConnecting;
  final bool isBusy;
  final Future<void> Function() onPressed;
  const _GoogleBrowserOAuthButton({
    required this.isNativeGoogleAuth, required this.isConnecting, required this.isBusy, required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const ValueKey('btn_google_browser_oauth'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      onPressed: isBusy ? null : onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          isConnecting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Icon(isNativeGoogleAuth ? Icons.account_circle_outlined : Icons.open_in_browser_rounded, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              isConnecting
                  ? (isNativeGoogleAuth ? 'Google OAuth 2.0 Onayı Bekleniyor...' : 'Tarayıcıda Google OAuth 2.0 Onayı Bekleniyor...')
                  : (isNativeGoogleAuth ? 'Google ile Giriş Yap (OAuth 2.0)' : 'Tarayıcıda Google ile Giriş Yap (Gerçek OAuth 2.0)'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _DriveFolderField extends StatelessWidget {
  final TextEditingController folderCtrl;
  final VoidCallback? onPickFolder;
  final Future<void> Function() onOpenSyncFolder;

  const _DriveFolderField({
    required this.folderCtrl,
    required this.onPickFolder,
    required this.onOpenSyncFolder,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: folderCtrl,
          decoration: const InputDecoration(
            labelText: 'Google Drive Masaüstü Klasörü (Otomatik / Seçimli)',
            hintText: r"G:\Drive'ım\Hasibu\CloudSync",
            prefixIcon: Icon(Icons.folder_shared_outlined),
          ),
        ),
        if (Platform.isWindows) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onPickFolder,
                icon: const Icon(Icons.folder_open_rounded, size: 18),
                label: const Text('Seç'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('btn_open_sync_folder_explorer'),
                onPressed: onOpenSyncFolder,
                icon: const Icon(Icons.launch_rounded, size: 16),
                label: const Text('Klasörü Aç'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _OAuthClientCredentialsRow extends StatelessWidget {
  final TextEditingController clientIdCtrl;
  final TextEditingController clientSecretCtrl;

  const _OAuthClientCredentialsRow({
    required this.clientIdCtrl,
    required this.clientSecretCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final clientIdField = TextField(
          controller: clientIdCtrl,
          decoration: const InputDecoration(
            labelText: 'ihasibu Google Cloud OAuth 2.0 Client ID',
            hintText: '123456-abc.apps.googleusercontent.com',
            prefixIcon: Icon(Icons.cloud_queue_rounded),
          ),
        );
        final clientSecretField = TextField(
          controller: clientSecretCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'OAuth 2.0 Client Secret (Masaüstü/Web)',
            hintText: 'GOCSPX-...',
            prefixIcon: Icon(Icons.lock_outline_rounded),
          ),
        );
        if (constraints.maxWidth >= 440) {
          return Row(
            children: [
              Expanded(child: clientIdField),
              const SizedBox(width: 8),
              Expanded(child: clientSecretField),
            ],
          );
        }
        return Column(
          children: [
            clientIdField,
            const SizedBox(height: 8),
            clientSecretField,
          ],
        );
      },
    );
  }
}

class _CloudStatusFeedbackBanner extends StatelessWidget {
  final String message;
  final bool isSuccess;

  const _CloudStatusFeedbackBanner({
    required this.message,
    required this.isSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor =
        isSuccess ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: baseColor.withValues(alpha: 0.45)),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color:
              isSuccess ? const Color(0xFF10B981) : const Color(0xFFD97706),
        ),
      ),
    );
  }
}
