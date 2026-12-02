import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../progress/state/progress_controller.dart';

Future<bool> showRestoreAccountSheet(
  BuildContext context, {
  bool isOnboarding = false,
}) async {
  final restored = await showModernPopup<bool>(
    context: context,
    builder: (_) => _RestoreAccountSheet(isOnboarding: isOnboarding),
  );
  return restored ?? false;
}

class _RestoreAccountSheet extends ConsumerStatefulWidget {
  const _RestoreAccountSheet({required this.isOnboarding});

  final bool isOnboarding;

  @override
  ConsumerState<_RestoreAccountSheet> createState() =>
      _RestoreAccountSheetState();
}

class _RestoreAccountSheetState extends ConsumerState<_RestoreAccountSheet> {
  final _codeController = TextEditingController();
  final _jsonController = TextEditingController();
  bool _busy = false;
  bool _showJsonBox = false;
  String? _errorText;

  @override
  void dispose() {
    _codeController.dispose();
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _restoreWithProvider(AuthProviderType provider) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorText = null;
    });
    try {
      final accountSvc = ref.read(cloudAccountServiceProvider);
      final local = ref.read(progressControllerProvider).progress;
      final res = await accountSvc.linkOrRestoreWithOAuth(provider, local);
      if (!mounted) return;
      if (res.status == CloudAuthActionStatus.cancelled) return;
      if (res.status == CloudAuthActionStatus.restored &&
          res.restoredProgressJson != null) {
        await _applyRestoredBackup(
          res.restoredProgressJson!,
          nickname: res.restoredNickname,
        );
        return;
      }
      if (res.status == CloudAuthActionStatus.linked) {
        setState(() {
          _errorText =
              'Bu ${provider.displayLabel} hesabında önceki yedek bulunamadı; mevcut ilerlemeye bağlandı.';
        });
        return;
      }
      setState(() => _errorText = res.message ?? 'Geri yükleme tamamlanamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreWithCode() async {
    if (_busy) return;
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _errorText = 'Lütfen kurtarma kodunu yazın.');
      return;
    }
    setState(() {
      _busy = true;
      _errorText = null;
    });
    try {
      final res =
          await ref.read(cloudAccountServiceProvider).restoreWithRecoveryCode(code);
      if (!mounted) return;
      if (res.status == CloudAuthActionStatus.restored &&
          res.restoredProgressJson != null) {
        await _applyRestoredBackup(
          res.restoredProgressJson!,
          nickname: res.restoredNickname,
        );
        return;
      }
      setState(() => _errorText = res.message ?? 'Kurtarma kodu geçersiz.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreFromJson() async {
    if (_busy) return;
    final raw = _jsonController.text.trim();
    if (raw.isEmpty) {
      setState(() => _errorText = 'Lütfen yedek JSON metnini yapıştırın.');
      return;
    }
    setState(() {
      _busy = true;
      _errorText = null;
    });
    try {
      final ctrl = ref.read(progressControllerProvider.notifier);
      final ok = await ctrl.importProgressJson(raw);
      if (!mounted) return;
      if (!ok) {
        setState(() => _errorText = 'Geçersiz JSON yedek verisi.');
        return;
      }
      if (widget.isOnboarding) await ctrl.completeOnboarding();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Çevrimdışı yedek geri yüklendi')),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyRestoredBackup(
    Map<String, dynamic> progressJson, {
    String? nickname,
  }) async {
    final ctrl = ref.read(progressControllerProvider.notifier);
    final ok = await ctrl.importProgressJson(jsonEncode(progressJson));
    if (!ok && mounted) {
      setState(() => _errorText = 'Yedek verisi okunamadı.');
      return;
    }
    if (widget.isOnboarding) await ctrl.completeOnboarding();
    final safeName = (nickname ?? '').trim();
    if (safeName.isNotEmpty) {
      ref.read(playerNicknameProvider.notifier).state = safeName;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          safeName.isEmpty
              ? 'Yedek başarıyla geri yüklendi'
              : 'Hoş geldin, $safeName! Yedek geri yüklendi.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final accountSvc = ref.watch(cloudAccountServiceProvider);
    final showGoogle = accountSvc.supportsOAuthProvider(AuthProviderType.google);
    final showApple = accountSvc.supportsOAuthProvider(AuthProviderType.apple);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.border, width: 1.4),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Yedeği Geri Yükle', style: theme.textTheme.headlineSmall)),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Bağlı hesabınla, kurtarma kodunla veya JSON yedeğinle ilerlemeni geri al.',
              style: theme.textTheme.bodyMedium?.copyWith(color: palette.inkMuted),
            ),
            if (showGoogle || showApple)
              _OAuthRestoreButtons(
                busy: _busy,
                showGoogle: showGoogle,
                showApple: showApple,
                onSelect: _restoreWithProvider,
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _codeController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kurtarma Kodu',
                hintText: 'CH-XXXX-XXXX-XXXX',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _restoreWithCode,
              icon: const Icon(Icons.cloud_download_outlined),
              label: Text(_busy ? 'Kontrol ediliyor...' : 'Kurtarma Kodu ile Yükle'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _showJsonBox = !_showJsonBox),
              child: Text(
                _showJsonBox
                    ? 'Çevrimdışı JSON alanını gizle'
                    : 'Çevrimdışı JSON yedeği yapıştır',
              ),
            ),
            if (_showJsonBox) ...[
              TextField(
                controller: _jsonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: '{"coins":...}',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _busy ? null : _restoreFromJson,
                child: const Text('JSON Yedeğini Yükle'),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(
                  color: palette.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OAuthRestoreButtons extends StatelessWidget {
  const _OAuthRestoreButtons({
    required this.busy,
    required this.showGoogle,
    required this.showApple,
    required this.onSelect,
  });

  final bool busy;
  final bool showGoogle;
  final bool showApple;
  final ValueChanged<AuthProviderType> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        if (showGoogle)
          FilledButton.icon(
            onPressed: busy ? null : () => onSelect(AuthProviderType.google),
            icon: const Icon(Icons.account_circle_outlined),
            label: const Text('Google ile Geri Yükle'),
          ),
        if (showApple) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : () => onSelect(AuthProviderType.apple),
            icon: const Icon(Icons.apple),
            label: const Text('Apple ile Geri Yükle'),
          ),
        ],
      ],
    );
  }
}
