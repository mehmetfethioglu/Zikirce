import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../data/models/cloud_models.dart';
import '../../../data/models/player_progress.dart';
import 'progress_controller.dart';

class AutoCloudSyncGate extends ConsumerStatefulWidget {
  const AutoCloudSyncGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoCloudSyncGate> createState() => _AutoCloudSyncGateState();
}

class _AutoCloudSyncGateState extends ConsumerState<AutoCloudSyncGate>
    with WidgetsBindingObserver {
  Timer? _debounceTimer;
  DateTime? _lastAttemptAt;
  bool _isSyncing = false;
  bool _suppressNextUpload = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (ref.read(cloudSyncServiceProvider).isEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncOnce();
        final rankAlerts =
            ref.read(progressControllerProvider).progress.rankAlertsEnabled;
        unawaited(
          ref
              .read(pushNotificationServiceProvider)
              .initAndSync(rankAlertsEnabled: rankAlerts),
        );
      });
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!ref.read(cloudSyncServiceProvider).isEnabled) return;
    final last = _lastAttemptAt;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 30)) {
      return;
    }
    _syncOnce();
  }

  Future<void> _syncOnce() async {
    if (!mounted || _isSyncing) return;
    final cloudSync = ref.read(cloudSyncServiceProvider);
    if (!cloudSync.isEnabled) return;

    _isSyncing = true;
    _lastAttemptAt = DateTime.now();
    try {
      final local = ref.read(progressControllerProvider).progress;
      final res = await cloudSync.syncProgress(local);
      if (!mounted) return;
      if (res.status == CloudSyncStatus.cloudNewer &&
          res.cloudProgressJson != null) {
        _suppressNextUpload = true;
        await ref
            .read(progressControllerProvider.notifier)
            .importProgressJson(jsonEncode(res.cloudProgressJson!));
        final cloudName = res.cloudNickname?.trim() ?? '';
        if (cloudName.isNotEmpty) {
          await cloudSync.updateNickname(cloudName);
          if (mounted) {
            ref.read(playerNicknameProvider.notifier).state = cloudName;
          }
        }
      }
    } on Exception catch (error) {
      debugPrint('Auto cloud sync skipped: $error');
    } finally {
      _isSyncing = false;
    }
  }

  void _scheduleDebouncedSync() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 4), _syncOnce);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PlayerProgress>(
      progressControllerProvider.select((s) => s.progress),
      (_, _) {
        if (!ref.read(cloudSyncServiceProvider).isEnabled) return;
        if (_suppressNextUpload) {
          _suppressNextUpload = false;
          return;
        }
        _scheduleDebouncedSync();
      },
    );
    return widget.child;
  }
}
