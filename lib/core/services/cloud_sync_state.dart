import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Senkronizasyon Durumu
enum CloudSyncStatus {
  idle,
  checking,
  syncing,
  success,
  error,
}

/// Senkronizasyon Durum Modeli
class CloudSyncState {
  final CloudSyncStatus status;
  final DateTime? lastSyncTime;
  final String? lastSyncedDevice;
  final String? errorMessage;
  final bool hasPendingChanges;

  const CloudSyncState({
    this.status = CloudSyncStatus.idle,
    this.lastSyncTime,
    this.lastSyncedDevice,
    this.errorMessage,
    this.hasPendingChanges = false,
  });

  CloudSyncState copyWith({
    CloudSyncStatus? status,
    DateTime? lastSyncTime,
    String? lastSyncedDevice,
    String? errorMessage,
    bool? hasPendingChanges,
  }) {
    return CloudSyncState(
      status: status ?? this.status,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      lastSyncedDevice: lastSyncedDevice ?? this.lastSyncedDevice,
      errorMessage: errorMessage,
      hasPendingChanges: hasPendingChanges ?? this.hasPendingChanges,
    );
  }
}

/// Shared Riverpod container/ref store resilient to transient WidgetRef disposal.
class CloudSyncRefStore {
  CloudSyncRefStore._();

  static ProviderContainer? _container;
  static Ref? _appRef;

  static void setContainer(ProviderContainer container) {
    _container = container;
  }

  static void setAppRef(Ref ref) {
    _appRef = ref;
  }

  static dynamic resolveRef(dynamic passedRef) {
    if (passedRef is Ref) {
      _appRef = passedRef;
      return passedRef;
    }
    if (_container != null) return _container;
    if (_appRef != null) return _appRef;
    return passedRef;
  }

  static T? safeRead<T>(dynamic ref, ProviderListenable<T> provider) {
    if (_container != null) {
      try {
        return _container!.read(provider);
      } catch (e) {
        debugPrint('[CloudSyncEngine] Container read notice: $e');
      }
    }
    if (_appRef != null) {
      try {
        return _appRef!.read(provider);
      } catch (e) {
        debugPrint('[CloudSyncEngine] AppRef read notice: $e');
      }
    }
    if (ref != null && ref != _appRef) {
      try {
        return (ref as dynamic).read(provider) as T?;
      } on StateError catch (e) {
        debugPrint('[CloudSyncEngine] StateError reading provider from transient ref: $e');
      } catch (e) {
        debugPrint('[CloudSyncEngine] Error reading provider from transient ref: $e');
      }
    }
    return null;
  }
}

/// Riverpod Senkronizasyon Notifier'ı
class CloudSyncNotifier extends StateNotifier<CloudSyncState> {
  final Ref ref;
  Timer? _idleResetTimer;

  CloudSyncNotifier(this.ref) : super(const CloudSyncState()) {
    CloudSyncRefStore.setAppRef(ref);
    _loadInitialState();
  }

  @override
  void dispose() {
    _idleResetTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialState() async {
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt('CloudSync_LastSyncTimestamp') ?? 0;
    final lastDev = prefs.getString('CloudSync_LastSyncedDevice');
    if (lastMs > 0 && mounted) {
      state = state.copyWith(
        lastSyncTime: DateTime.fromMillisecondsSinceEpoch(lastMs),
        lastSyncedDevice: lastDev,
      );
    }
  }

  void setStatus(CloudSyncStatus status, {String? error, String? device}) {
    if (!mounted) return;
    state = state.copyWith(
      status: status,
      errorMessage: error,
      lastSyncedDevice: device ?? state.lastSyncedDevice,
      lastSyncTime: status == CloudSyncStatus.success ? DateTime.now() : state.lastSyncTime,
    );

    _idleResetTimer?.cancel();
    if (status == CloudSyncStatus.success || status == CloudSyncStatus.error) {
      _idleResetTimer = Timer(const Duration(milliseconds: 2000), () {
        if (mounted && state.status == status) {
          state = state.copyWith(status: CloudSyncStatus.idle);
        }
      });
    }
  }

  void markPendingChanges() {
    if (!mounted) return;
    state = state.copyWith(hasPendingChanges: true);
  }

  void clearPendingChanges() {
    if (!mounted) return;
    state = state.copyWith(hasPendingChanges: false);
  }
}
