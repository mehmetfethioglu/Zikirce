import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../progress/state/progress_controller.dart';

class CloudSyncSection extends ConsumerStatefulWidget {
  const CloudSyncSection({super.key});

  @override
  ConsumerState<CloudSyncSection> createState() => _CloudSyncSectionState();
}

class _CloudSyncSectionState extends ConsumerState<CloudSyncSection> {
  bool _isSyncing = false;
  bool _isCheckingContent = false;

  Future<void> _editNickname() async {
    final cloudSync = ref.read(cloudSyncServiceProvider);
    final nextName = await showDialog<String>(
      context: context,
      builder: (_) => _NicknameEditDialog(initial: cloudSync.identity.nickname),
    );
    if (nextName == null || !mounted) return;
    await cloudSync.updateNickname(nextName);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Takma ad güncellendi: ${cloudSync.identity.nickname}'),
      ),
    );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Bulut eşitleme tamamlandı'),
        ),
      );
    } on Exception catch (error) {
      debugPrint('Cloud sync trigger error: $error');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.message ?? 'Külliyat sürümü: v${result.activeVersion}',
          ),
        ),
      );
    } on Exception catch (error) {
      debugPrint('Corpus update check error: $error');
    } finally {
      if (mounted) setState(() => _isCheckingContent = false);
    }
  }

  String _formatSyncTime(DateTime? dt) {
    if (dt == null) return 'Henüz eşitlenmedi';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return 'Son eşitleme: ${dt.day}.${dt.month}.${dt.year} $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final cloudSync = ref.watch(cloudSyncServiceProvider);
    final levelRepo = ref.watch(levelRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Bulut & Güncellemeler', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        Material(
          color: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: palette.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.badge_outlined, color: palette.accent),
                title: const Text('Sıralama Takma Adı'),
                subtitle: Text(cloudSync.identity.nickname),
                trailing: Icon(Icons.edit_outlined, color: palette.inkMuted),
                onTap: _editNickname,
              ),
              Divider(color: palette.border, height: 1),
              ListTile(
                leading: Icon(Icons.cloud_sync_outlined, color: palette.accent),
                title: const Text('Bulut Yedeği'),
                subtitle: Text(_formatSyncTime(cloudSync.lastSyncedAt)),
                trailing: TextButton(
                  onPressed: _isSyncing ? null : _syncNow,
                  child: Text(_isSyncing ? 'Eşitleniyor...' : 'Şimdi Eşitle'),
                ),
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

class _NicknameEditDialog extends StatefulWidget {
  const _NicknameEditDialog({required this.initial});

  final String initial;

  @override
  State<_NicknameEditDialog> createState() => _NicknameEditDialogState();
}

class _NicknameEditDialogState extends State<_NicknameEditDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sıralama Takma Adı'),
      content: TextField(
        controller: _controller,
        maxLength: 24,
        decoration: const InputDecoration(
          hintText: 'Örn. MektepliOkur',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
