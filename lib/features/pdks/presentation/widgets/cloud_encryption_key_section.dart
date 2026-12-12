import 'package:flutter/material.dart';

import '../../../../core/services/google_drive_sync_service.dart';
import 'cloud_pairing_qr_dialog.dart';
import 'hasibu_theme_palette.dart';

/// Cihazlar arası yedek şifreleme modu, ortak parola, QR eşleştirme ve ham anahtar bölümü.
class CloudEncryptionKeySection extends StatefulWidget {
  final HasibuPalette pal;
  final CloudEncryptionKeyMode encryptionMode;
  final TextEditingController passphraseCtrl;
  final TextEditingController workspaceKeyCtrl;
  final bool isBusy;
  final Future<void> Function(CloudEncryptionKeyMode mode) onModeChanged;
  final Future<void> Function() onSavePassphrase;
  final Future<String> Function() onResolveWorkspaceKey;
  final Future<void> Function() onCopyWorkspaceKey;
  final Future<void> Function() onUpdateWorkspaceKey;

  const CloudEncryptionKeySection({
    super.key,
    required this.pal,
    required this.encryptionMode,
    required this.passphraseCtrl,
    required this.workspaceKeyCtrl,
    required this.isBusy,
    required this.onModeChanged,
    required this.onSavePassphrase,
    required this.onResolveWorkspaceKey,
    required this.onCopyWorkspaceKey,
    required this.onUpdateWorkspaceKey,
  });

  @override
  State<CloudEncryptionKeySection> createState() =>
      _CloudEncryptionKeySectionState();
}

class _CloudEncryptionKeySectionState extends State<CloudEncryptionKeySection> {
  bool _obscurePassphrase = true;
  bool _obscureWorkspaceKey = true;

  Future<void> _openPairingQr() async {
    var activeKey = widget.workspaceKeyCtrl.text.trim();
    if (activeKey.isEmpty) {
      activeKey = await widget.onResolveWorkspaceKey();
      widget.workspaceKeyCtrl.text = activeKey;
    }
    if (!mounted || activeKey.isEmpty) return;
    await showCloudPairingQrDialog(context, activeKey: activeKey);
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.pal;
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cihazlar Arası Yedek Şifreleme & Kolay Eşleştirme',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: pal.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Otomatik modda aynı Google hesabındaki telefon ve bilgisayarınız anahtar kopyalamadan yedekleri açar.',
              style: TextStyle(fontSize: 11, color: pal.textSecondary),
            ),
            const SizedBox(height: 6),
            _EncryptionModeSelector(
              pal: pal,
              encryptionMode: widget.encryptionMode,
              isBusy: widget.isBusy,
              onModeChanged: widget.onModeChanged,
            ),
            if (widget.encryptionMode ==
                CloudEncryptionKeyMode.customPassphrase) ...[
              const SizedBox(height: 8),
              _CustomPassphraseRow(
                passphraseCtrl: widget.passphraseCtrl,
                obscurePassphrase: _obscurePassphrase,
                isBusy: widget.isBusy,
                onToggleObscure: () =>
                    setState(() => _obscurePassphrase = !_obscurePassphrase),
                onSavePassphrase: widget.onSavePassphrase,
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('btn_show_pairing_qr'),
                  onPressed: _openPairingQr,
                  icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                  label: const Text('Cihaz Eşleştirme QR Kodu'),
                ),
              ],
            ),
            _WorkspaceKeyExpansionTile(
              pal: pal,
              workspaceKeyCtrl: widget.workspaceKeyCtrl,
              obscureWorkspaceKey: _obscureWorkspaceKey,
              onToggleObscure: () =>
                  setState(() => _obscureWorkspaceKey = !_obscureWorkspaceKey),
              onCopyWorkspaceKey: widget.onCopyWorkspaceKey,
              onUpdateWorkspaceKey: widget.onUpdateWorkspaceKey,
            ),
          ],
        ),
      ),
    );
  }
}

class _EncryptionModeSelector extends StatelessWidget {
  final HasibuPalette pal;
  final CloudEncryptionKeyMode encryptionMode;
  final bool isBusy;
  final Future<void> Function(CloudEncryptionKeyMode mode) onModeChanged;

  const _EncryptionModeSelector({
    required this.pal, required this.encryptionMode, required this.isBusy, required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return RadioGroup<CloudEncryptionKeyMode>(
      groupValue: encryptionMode,
      onChanged: (mode) {
        if (mode != null && !isBusy) onModeChanged(mode);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioListTile<CloudEncryptionKeyMode>(
            key: const ValueKey('encryption_mode_account_auto'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            enabled: !isBusy,
            value: CloudEncryptionKeyMode.accountAuto,
            title: Text(
              'Otomatik (Aynı Google Hesabı — Önerilen)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: pal.textPrimary),
            ),
            subtitle: Text(
              'Ek şifre veya anahtar taşımadan aynı Gmail hesabındaki cihazları eşleştirir.',
              style: TextStyle(fontSize: 11, color: pal.textSecondary),
            ),
          ),
          RadioListTile<CloudEncryptionKeyMode>(
            key: const ValueKey('encryption_mode_custom'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            enabled: !isBusy,
            value: CloudEncryptionKeyMode.customPassphrase,
            title: Text(
              'Özel Bulut Şifreleme Parolası (Ekstra Güvenlik)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: pal.textPrimary),
            ),
            subtitle: Text(
              'Tüm cihazlarda aynı kısa parolayı girerek uçtan uca şifreleme kullanın.',
              style: TextStyle(fontSize: 11, color: pal.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomPassphraseRow extends StatelessWidget {
  final TextEditingController passphraseCtrl;
  final bool obscurePassphrase;
  final bool isBusy;
  final VoidCallback onToggleObscure;
  final Future<void> Function() onSavePassphrase;

  const _CustomPassphraseRow({
    required this.passphraseCtrl,
    required this.obscurePassphrase,
    required this.isBusy,
    required this.onToggleObscure,
    required this.onSavePassphrase,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 280,
          child: TextField(
            key: const ValueKey('cloud_sync_passphrase_field'),
            controller: passphraseCtrl,
            obscureText: obscurePassphrase,
            decoration: InputDecoration(
              isDense: true,
              labelText: 'Ortak Bulut Parolası',
              hintText: 'Örn. Sirket2026!',
              prefixIcon: const Icon(Icons.password_rounded, size: 18),
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassphrase
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                ),
                onPressed: onToggleObscure,
              ),
            ),
          ),
        ),
        FilledButton.tonalIcon(
          key: const ValueKey('btn_save_cloud_passphrase'),
          onPressed: isBusy ? null : onSavePassphrase,
          icon: const Icon(Icons.lock_reset_rounded, size: 16),
          label: const Text('Parolayı Kaydet'),
        ),
      ],
    );
  }
}

class _WorkspaceKeyExpansionTile extends StatelessWidget {
  final HasibuPalette pal;
  final TextEditingController workspaceKeyCtrl;
  final bool obscureWorkspaceKey;
  final VoidCallback onToggleObscure;
  final Future<void> Function() onCopyWorkspaceKey;
  final Future<void> Function() onUpdateWorkspaceKey;

  const _WorkspaceKeyExpansionTile({
    required this.pal,
    required this.workspaceKeyCtrl,
    required this.obscureWorkspaceKey,
    required this.onToggleObscure,
    required this.onCopyWorkspaceKey,
    required this.onUpdateWorkspaceKey,
  });

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(
        'Gelişmiş: Ham Çalışma Alanı Anahtarı (Workspace Key)',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: pal.textPrimary,
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: workspaceKeyCtrl,
                obscureText: obscureWorkspaceKey,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Aktif Çalışma Alanı Anahtarı',
                  prefixIcon: const Icon(Icons.vpn_key_rounded, size: 18),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: obscureWorkspaceKey
                            ? 'Anahtarı Göster'
                            : 'Anahtarı Gizle',
                        icon: Icon(
                          obscureWorkspaceKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 18,
                        ),
                        onPressed: onToggleObscure,
                      ),
                      IconButton(
                        tooltip: 'Anahtarı Kopyala',
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        onPressed: onCopyWorkspaceKey,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  key: const ValueKey('btn_save_workspace_key'),
                  onPressed: onUpdateWorkspaceKey,
                  icon: const Icon(Icons.key_rounded, size: 16),
                  label: const Text('Anahtarı Güncelle'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
