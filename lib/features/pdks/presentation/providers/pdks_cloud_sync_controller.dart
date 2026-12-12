import 'package:flutter/foundation.dart';

import '../../../../core/services/cloud_auto_sync_coordinator.dart';
import '../../../../core/services/google_drive_sync_service.dart';
import '../../domain/pdks_models.dart';
import 'pdks_dashboard_state.dart';

/// Google Drive yedekleme, geri yükleme, otomatik periyodik eşitleme ve oturum yenileme akışlarını yönetir.
class PdksCloudSyncController {
  final GoogleDriveSyncService _syncService;
  final CloudAutoSyncCoordinator _autoSyncCoordinator;
  final PdksDashboardState Function() _readState;
  final void Function(PdksDashboardState) _writeState;
  final bool Function() _isMounted;
  final void Function() _refreshDashboard;
  final void Function() _configureAutoPollTimer;
  final void Function() _configureAutoCloudBackupTimer;

  PdksCloudSyncController({
    required GoogleDriveSyncService syncService,
    required CloudAutoSyncCoordinator autoSyncCoordinator,
    required PdksDashboardState Function() readState,
    required void Function(PdksDashboardState) writeState,
    required bool Function() isMounted,
    required void Function() refreshDashboard,
    required void Function() configureAutoPollTimer,
    required void Function() configureAutoCloudBackupTimer,
  })  : _syncService = syncService,
        _autoSyncCoordinator = autoSyncCoordinator,
        _readState = readState,
        _writeState = writeState,
        _isMounted = isMounted,
        _refreshDashboard = refreshDashboard,
        _configureAutoPollTimer = configureAutoPollTimer,
        _configureAutoCloudBackupTimer = configureAutoCloudBackupTimer;

  DriveSyncStatus _writeLockError(String actionLabel) {
    final current = _readState();
    final errStatus = current.syncStatus.copyWith(
      stage: DriveSyncStage.error,
      message:
          'KİLİTLİ (Salt-Okunur Mod): ${current.licenseStatusMessage} — $actionLabel devre dışı bırakıldı.',
    );
    _writeState(current.copyWith(syncStatus: errStatus));
    return errStatus;
  }

  void _beginBusySync(String message) {
    final current = _readState();
    _writeState(
      current.copyWith(
        isCloudBusy: true,
        syncStatus: current.syncStatus.copyWith(
          stage: DriveSyncStage.syncing,
          message: message,
        ),
      ),
    );
  }

  DriveSyncStatus _recordSyncError(String message) {
    final st = _readState();
    final errStatus = st.syncStatus.copyWith(
      stage: DriveSyncStage.error,
      lastSyncTime: DateTime.now(),
      message: message,
    );
    if (_isMounted()) _writeState(st.copyWith(syncStatus: errStatus));
    return errStatus;
  }

  void _endBusySync() {
    if (_isMounted()) _writeState(_readState().copyWith(isCloudBusy: false));
  }

  /// Zamanlayıcı tarafından tetiklenen periyodik otomatik bulut yedeklemesi.
  Future<DriveSyncStatus> runAutomaticCloudBackup() async {
    final current = _readState();
    if (!_isMounted() ||
        current.isCommercialWriteLocked ||
        current.isCloudBusy ||
        !current.companySettings.autoCloudBackupEnabled) {
      return current.syncStatus;
    }
    try {
      final isEmployeePortal = current.authSession.role == UserRole.employee;
      final status = await _syncService.pushToCloud(
        deviceName: 'Hasibu Otomatik Bulut Yedekleme',
        force: false,
        isEmployeePortalOnly: isEmployeePortal,
        employeeCardNo: current.authSession.employeeCardNo,
        operationLabel: 'auto_backup',
      );
      if (_isMounted()) _writeState(_readState().copyWith(syncStatus: status));
      return status;
    } catch (e) {
      debugPrint('Otomatik bulut yedekleme uyarısı: $e');
      return _readState().syncStatus;
    }
  }

  /// Veri değişikliği sonrası otomatik bulut yedeklemesini tetikler.
  Future<void> pushAutoBackupOnChange(
    String deviceName, {
    bool force = true,
    bool isEmployeePortalOnly = false,
    String? employeeCardNo,
  }) async {
    final current = _readState();
    if (!_isMounted() ||
        current.isCommercialWriteLocked ||
        !current.companySettings.autoCloudBackupEnabled ||
        !current.companySettings.autoCloudBackupOnChange) {
      return;
    }
    try {
      final result = await _syncService.pushToCloud(
        deviceName: deviceName,
        force: force,
        isEmployeePortalOnly: isEmployeePortalOnly,
        employeeCardNo: employeeCardNo,
        operationLabel: 'auto_backup',
      );
      if (_isMounted()) _writeState(_readState().copyWith(syncStatus: result));
    } catch (e) {
      debugPrint('$deviceName bulut senkronizasyon uyarısı: $e');
    }
  }

  /// Manuel Google Drive Yedekleme & Cihazlar Arası Uzlaştırma
  Future<void> syncWithGoogleDriveNow() async {
    final current = _readState();
    if (current.isCommercialWriteLocked) {
      _writeLockError('Google Drive senkronizasyonu');
      return;
    }
    final isEmployeePortal = current.authSession.role == UserRole.employee;
    _beginBusySync('Google Drive (AES-256-GCM) ile eşitleniyor...');
    try {
      final pullStatus = await _syncService.pullAndReconcile(
        isEmployeePortalOnly: isEmployeePortal,
      );
      if (!_isMounted()) return;
      if (pullStatus.stage == DriveSyncStage.error) {
        _refreshDashboard();
        if (_isMounted()) _writeState(_readState().copyWith(syncStatus: pullStatus));
        return;
      }
      final pushStatus = await _syncService.pushToCloud(
        deviceName: 'Hasibu Cihaz Senkronizasyonu',
        force: true,
        isEmployeePortalOnly: isEmployeePortal,
        employeeCardNo: _readState().authSession.employeeCardNo,
        operationLabel: 'sync',
      );
      if (!_isMounted()) return;
      _refreshDashboard();
      if (_isMounted()) _writeState(_readState().copyWith(syncStatus: pushStatus));
    } catch (e) {
      debugPrint('PdksProviders: syncWithGoogleDriveNow hatası: $e');
      _recordSyncError('Google Drive eşitleme hatası: $e');
    } finally {
      _endBusySync();
    }
  }

  /// Buluta anında manuel şifreli yedekleme yapar (Buluta Yedekle).
  Future<DriveSyncStatus> backupToCloudNow({String? profileId}) async {
    final current = _readState();
    if (current.isCommercialWriteLocked) {
      return _writeLockError('Buluta yedekleme');
    }
    final isEmployeePortal = current.authSession.role == UserRole.employee;
    _beginBusySync('Bulut yedeği hazırlanıp yükleniyor...');
    try {
      final status = await _syncService.pushToCloud(
        deviceName: 'Hasibu Manuel Bulut Yedekleme',
        force: true,
        isEmployeePortalOnly: isEmployeePortal,
        employeeCardNo: _readState().authSession.employeeCardNo,
        profileId: profileId,
        operationLabel: 'backup',
      );
      if (_isMounted()) _writeState(_readState().copyWith(syncStatus: status));
      if (_isMounted() && status.isTrulySynced) {
        await refreshAvailableCloudBackups();
      }
      return status;
    } catch (e) {
      debugPrint('PdksProviders: backupToCloudNow hatası: $e');
      return _recordSyncError('Buluta yedekleme hatası: $e');
    } finally {
      _endBusySync();
    }
  }

  /// Buluttan şifreli yedeği indirir ve seçilen stratejiye göre geri yükler (Buluttan Yükle).
  Future<({DriveSyncStatus status, CloudRestoreSummary? summary})>
      restoreFromCloudNow({
    String? profileId,
    CloudRestoreMode mode = CloudRestoreMode.merge,
    bool cloudOnly = false,
    String? overrideWorkspaceKey,
  }) async {
    final current = _readState();
    if (current.isCommercialWriteLocked) {
      return (status: _writeLockError('Buluttan geri yükleme'), summary: null);
    }
    final isEmployeePortal = current.authSession.role == UserRole.employee;
    _beginBusySync('Bulut yedeği indiriliyor ve uygulanıyor...');
    try {
      final res = await _syncService.restoreFromCloud(
        profileId: profileId,
        mode: mode,
        isEmployeePortalOnly: isEmployeePortal,
        cloudOnly: cloudOnly,
        overrideWorkspaceKey: overrideWorkspaceKey,
      );
      if (!_isMounted()) return res;
      if (res.summary != null || res.status.isTrulySynced) {
        _refreshDashboard();
        _configureAutoPollTimer();
        _configureAutoCloudBackupTimer();
      }
      if (_isMounted()) {
        _writeState(
          _readState().copyWith(
            syncStatus: res.status,
            lastRestoreSummary: res.summary != null ? () => res.summary : null,
          ),
        );
      }
      return res;
    } catch (e) {
      debugPrint('PdksProviders: restoreFromCloudNow hatası: $e');
      return (status: _recordSyncError('Buluttan yükleme hatası: $e'), summary: null);
    } finally {
      _endBusySync();
    }
  }

  /// Bağlı Google Drive hesabındaki ve klasöründeki tüm yedek profillerini tarar.
  Future<List<CloudBackupProfileInfo>> refreshAvailableCloudBackups() async {
    final list = await _syncService.listAvailableCloudBackups();
    if (_isMounted()) _writeState(_readState().copyWith(availableCloudBackups: list));
    return list;
  }

  /// Bulutta daha yeni yedek varsa indirip uygular.
  Future<CloudAutoPullCheckResult> checkAndPullNewerCloudBackup({
    String trigger = 'startup',
    bool forceCheck = false,
  }) async {
    final current = _readState();
    if (!_isMounted() || current.isCommercialWriteLocked || current.isCloudBusy) {
      return const CloudAutoPullCheckResult(
        outcome: CloudAutoPullOutcome.skippedBusy,
        message: 'Bulut işlemi şu anda meşgul.',
      );
    }
    final res = await _autoSyncCoordinator.checkAndPullIfNewer(
      trigger: trigger,
      isEmployeePortalOnly: current.authSession.role == UserRole.employee,
      forceCheck: forceCheck,
    );
    if (res.outcome == CloudAutoPullOutcome.pulledNewer && _isMounted()) {
      _refreshDashboard();
      _configureAutoPollTimer();
      _configureAutoCloudBackupTimer();
      final st = _readState();
      _writeState(
        st.copyWith(
          syncStatus: res.status ?? st.syncStatus,
          lastRestoreSummary: res.summary != null ? () => res.summary : null,
        ),
      );
    }
    return res;
  }

  /// Periyodik bulut senkronizasyonu (önce çek, sonra otomatik yedekle).
  Future<void> runPeriodicCloudSync() async {
    final current = _readState();
    if (!_isMounted() ||
        current.isCommercialWriteLocked ||
        current.isCloudBusy ||
        !current.companySettings.autoCloudBackupEnabled) {
      return;
    }
    await checkAndPullNewerCloudBackup(trigger: 'periodic');
    await runAutomaticCloudBackup();
  }

  /// Uygulama yeniden açıldığında kalıcı Google Bulut oturumunu geri yükler.
  Future<void> restorePersistedGoogleSession({bool autoPullIfNewer = true}) async {
    final restored = await _syncService.restorePersistedGoogleSession();
    if (_isMounted() && restored != null) {
      final st = _readState();
      _writeState(st.copyWith(syncStatus: restored));
      if (autoPullIfNewer && !st.isCommercialWriteLocked) {
        await checkAndPullNewerCloudBackup(trigger: 'startup');
      }
    }
  }
}
