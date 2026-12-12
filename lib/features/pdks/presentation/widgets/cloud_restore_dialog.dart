import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import 'hasibu_theme_palette.dart';

/// Buluttan Geri Yükleme (Seçenekli Birleştir / Üzerine Yaz) alt diyalogu.
Future<CloudRestoreSummary?> showCloudRestoreDialog(
  BuildContext context,
  WidgetRef ref, {
  String? initialProfileId,
}) {
  final initSettings = ref.read(pdksDashboardProvider).companySettings;
  return showDialog<CloudRestoreSummary>(
    context: context,
    builder: (_) => _CloudRestoreDialog(
      hostRef: ref,
      initialProfileId: initialProfileId ?? initSettings.cloudProfileId,
    ),
  );
}

class _CloudRestoreDialog extends StatefulWidget {
  final WidgetRef hostRef;
  final String initialProfileId;
  const _CloudRestoreDialog({required this.hostRef, required this.initialProfileId});

  @override
  State<_CloudRestoreDialog> createState() => _CloudRestoreDialogState();
}

class _CloudRestoreDialogState extends State<_CloudRestoreDialog> {
  late final TextEditingController _profileCtrl;
  late final TextEditingController _keyCtrl;
  CloudRestoreMode _selectedMode = CloudRestoreMode.merge;
  bool _cloudOnly = Platform.isAndroid || Platform.isIOS;
  bool _confirmedReplace = false;
  bool _isRunning = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _profileCtrl = TextEditingController(text: widget.initialProfileId);
    _keyCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _profileCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isRunning = true;
      _errorMsg = null;
    });
    final res = await widget.hostRef.read(pdksDashboardProvider.notifier).restoreFromCloudNow(
          profileId: _profileCtrl.text.trim(),
          mode: _selectedMode,
          cloudOnly: _cloudOnly,
          overrideWorkspaceKey: _keyCtrl.text.trim().isEmpty ? null : _keyCtrl.text.trim(),
        );
    if (!mounted) return;
    if (res.summary != null) {
      Navigator.of(context).pop(res.summary);
    } else {
      setState(() {
        _isRunning = false;
        _errorMsg = res.status.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final canSubmit = !_isRunning && (_selectedMode != CloudRestoreMode.replace || _confirmedReplace);

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.cloud_download_rounded, color: Color(0xFF0284C7)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Buluttan Yükle (Geri Yükleme Seçenekleri)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const ValueKey('restore_dialog_profile_field'),
                controller: _profileCtrl,
                decoration: const InputDecoration(
                  labelText: 'Yüklenecek Yedek Profili (Kasa Kodu)',
                  hintText: 'default veya sube_bursa',
                  prefixIcon: Icon(Icons.folder_special_outlined),
                ),
              ),
              const SizedBox(height: 12),
              _RestoreModeSelector(
                pal: pal,
                selectedMode: _selectedMode,
                isRunning: _isRunning,
                onChanged: (val) => setState(() {
                  _selectedMode = val;
                  _errorMsg = null;
                }),
              ),
              if (_selectedMode == CloudRestoreMode.replace) ...[
                const SizedBox(height: 6),
                _ReplaceWarningBanner(
                  confirmedReplace: _confirmedReplace,
                  isRunning: _isRunning,
                  onChanged: (v) => setState(() => _confirmedReplace = v),
                ),
              ],
              const SizedBox(height: 6),
              CheckboxListTile(
                key: const ValueKey('restore_cloud_only_check'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: _cloudOnly,
                onChanged: _isRunning ? null : (v) => setState(() => _cloudOnly = v ?? false),
                title: const Text('Yalnızca Google Drive bulutundan/klasöründen indir', style: TextStyle(fontSize: 12.5)),
                subtitle: Text('Yerel önbellek yedeğini atlar; yeni cihaz kurulumunda önerilir.', style: TextStyle(fontSize: 11, color: pal.textSecondary)),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('restore_workspace_key_field'),
                controller: _keyCtrl,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Bulut Şifreleme Parolası veya Cihaz Anahtarı (İsteğe Bağlı)',
                  hintText: 'Özel parola belirlediyseniz parolanızı girin; Otomatik modda boş bırakın',
                  prefixIcon: Icon(Icons.key_rounded, size: 18),
                ),
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(_errorMsg!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFDC2626))),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isRunning ? null : () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton.icon(
          key: const ValueKey('btn_confirm_cloud_restore'),
          onPressed: canSubmit ? _submit : null,
          icon: _isRunning
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.cloud_download_rounded, size: 18),
          label: Text(_isRunning ? 'Yükleniyor...' : 'Geri Yüklemeyi Başlat'),
        ),
      ],
    );
  }
}

class _RestoreModeSelector extends StatelessWidget {
  final HasibuPalette pal;
  final CloudRestoreMode selectedMode;
  final bool isRunning;
  final ValueChanged<CloudRestoreMode> onChanged;
  const _RestoreModeSelector({required this.pal, required this.selectedMode, required this.isRunning, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Geri Yükleme Yöntemi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: pal.textPrimary)),
        const SizedBox(height: 6),
        RadioGroup<CloudRestoreMode>(
          groupValue: selectedMode,
          onChanged: (val) {
            if (!isRunning && val != null) onChanged(val);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final mode in CloudRestoreMode.values)
                RadioListTile<CloudRestoreMode>(
                  key: ValueKey('restore_mode_${mode.name}'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  enabled: !isRunning,
                  value: mode,
                  title: Text(mode.label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: pal.textPrimary)),
                  subtitle: Text(mode.description, style: TextStyle(fontSize: 11.5, color: pal.textSecondary)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReplaceWarningBanner extends StatelessWidget {
  final bool confirmedReplace;
  final bool isRunning;
  final ValueChanged<bool> onChanged;
  const _ReplaceWarningBanner({required this.confirmedReplace, required this.isRunning, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.4)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dikkat: Tam Geri Yükleme mevcut yerel personelleri, hareketleri, izinleri ve kullanıcıları temizleyerek buluttaki yedek ile birebir değiştirir (denetim izi logları korunur).',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFDC2626)),
            ),
            CheckboxListTile(
              key: const ValueKey('restore_replace_confirm_check'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: confirmedReplace,
              onChanged: isRunning ? null : (v) => onChanged(v ?? false),
              title: const Text('Yerel verilerin üstüne yazılmasını onaylıyorum', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
