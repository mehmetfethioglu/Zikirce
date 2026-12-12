import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/pdks/domain/pdks_models.dart';
import 'google_drive_sync_service.dart';

/// Bulut senkronizasyonu kontrol / yedekleme sıklığı seçenekleri (SSOT).
abstract final class CloudSyncIntervalPresets {
  static const int minMinutes = 1;
  static const int maxMinutes = 1440;
  static const List<int> presets = <int>[1, 5, 10, 15, 30, 60, 180, 360, 1440];

  static int normalize(int minutes) => minutes.clamp(minMinutes, maxMinutes);

  static List<int> optionsWithCurrent(int currentMinutes) {
    final set = <int>{...presets, normalize(currentMinutes)};
    final sorted = set.toList()..sort();
    return sorted;
  }

  static String formatMinutes(int minutes, {bool compact = false}) {
    final m = normalize(minutes);
    if (m < 60) return '$m dk';
    if (m % 60 == 0) {
      final h = m ~/ 60;
      return compact ? '$h sa' : '$h saat ($m dk)';
    }
    final h = m ~/ 60;
    final rem = m % 60;
    return '$h sa $rem dk';
  }
}

/// Son bilinen bulut yedek sürümünü (filigran / watermark) cihazda kalıcı olarak tutar.
@immutable
class CloudSyncWatermark {
  final String gmail;
  final String profileId;
  final DateTime? remoteModifiedAtUtc;
  final int? remoteSizeBytes;
  final String? lastHash;
  final String? lastExportedAtIso;
  final DateTime? updatedAtUtc;

  const CloudSyncWatermark({
    required this.gmail,
    required this.profileId,
    this.remoteModifiedAtUtc,
    this.remoteSizeBytes,
    this.lastHash,
    this.lastExportedAtIso,
    this.updatedAtUtc,
  });

  static String storageKey(String profileId) =>
      'hasibu_cloud_watermark_v1_$profileId';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'gmail': gmail,
        'profileId': profileId,
        'remoteModifiedAtUtc': remoteModifiedAtUtc?.toUtc().toIso8601String(),
        'remoteSizeBytes': remoteSizeBytes,
        'lastHash': lastHash,
        'lastExportedAtIso': lastExportedAtIso,
        'updatedAtUtc': updatedAtUtc?.toUtc().toIso8601String(),
      };

  factory CloudSyncWatermark.fromJson(Map<String, dynamic> json) {
    return CloudSyncWatermark(
      gmail: (json['gmail'] as String? ?? '').trim().toLowerCase(),
      profileId: GoogleDriveSyncService.normalizeCloudProfileId(
        json['profileId'] as String?,
      ),
      remoteModifiedAtUtc: DateTime.tryParse(
        json['remoteModifiedAtUtc'] as String? ?? '',
      )?.toUtc(),
      remoteSizeBytes: (json['remoteSizeBytes'] as num?)?.toInt(),
      lastHash: json['lastHash'] as String?,
      lastExportedAtIso: json['lastExportedAtIso'] as String?,
      updatedAtUtc:
          DateTime.tryParse(json['updatedAtUtc'] as String? ?? '')?.toUtc(),
    );
  }
}

enum CloudAutoPullOutcome {
  pulledNewer,
  alreadyUpToDate,
  noRemoteBackup,
  skippedDisconnected,
  skippedBusy,
  skippedError,
}

@immutable
class CloudAutoPullCheckResult {
  final CloudAutoPullOutcome outcome;
  final DriveSyncStatus? status;
  final CloudRestoreSummary? summary;
  final DateTime? remoteModifiedAt;
  final String message;

  const CloudAutoPullCheckResult({
    required this.outcome,
    this.status,
    this.summary,
    this.remoteModifiedAt,
    required this.message,
  });
}

/// Açılışta ve belirlenen periyotlarda buluttaki yedeği denetleyip daha güncel
/// bir sürüm varsa otomatik çeken tek sorumluluklu koordinatör.
class CloudAutoSyncCoordinator {
  final GoogleDriveSyncService _syncService;
  final FlutterSecureStorage _secureStorage;
  final Map<String, CloudSyncWatermark> _memoryWatermarks =
      <String, CloudSyncWatermark>{};
  Timer? _periodicTimer;
  Future<CloudAutoPullCheckResult>? _inFlightCheck;

  CloudAutoSyncCoordinator({
    required GoogleDriveSyncService syncService,
    FlutterSecureStorage? secureStorage,
  })  : _syncService = syncService,
        _secureStorage = secureStorage ?? syncService.secureStorage {
    _syncService.setWatermarkObserver(_onSyncServiceStatus);
  }

  Future<void> _onSyncServiceStatus(
    DriveSyncStatus status, {
    String? exportedAtIso,
  }) async {
    if (!status.isTrulySynced) return;
    final profileId =
        GoogleDriveSyncService.normalizeCloudProfileId(status.cloudProfileId);
    final gmail = status.connectedGmail.trim().toLowerCase();
    final watermark = CloudSyncWatermark(
      gmail: gmail,
      profileId: profileId,
      remoteModifiedAtUtc: (status.lastSyncTime ?? DateTime.now()).toUtc(),
      remoteSizeBytes: status.syncedBytes > 0 ? status.syncedBytes : null,
      lastHash: status.lastHash,
      lastExportedAtIso: exportedAtIso,
      updatedAtUtc: DateTime.now().toUtc(),
    );
    _memoryWatermarks[profileId] = watermark;
    await persistWatermark(_secureStorage, watermark);
  }

  static Future<void> persistWatermark(
    FlutterSecureStorage storage,
    CloudSyncWatermark watermark,
  ) async {
    try {
      await storage.write(
        key: CloudSyncWatermark.storageKey(watermark.profileId),
        value: jsonEncode(watermark.toJson()),
      );
    } catch (e) {
      debugPrint('CloudAutoSyncCoordinator: filigran yazma uyarısı: $e');
    }
  }

  Future<CloudSyncWatermark?> _loadWatermark(String profileId) async {
    try {
      final raw = await _secureStorage.read(
        key: CloudSyncWatermark.storageKey(profileId),
      );
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final wm = CloudSyncWatermark.fromJson(decoded);
        _memoryWatermarks[profileId] = wm;
        return wm;
      }
      if (decoded is Map) {
        final wm = CloudSyncWatermark.fromJson(
          Map<String, dynamic>.from(decoded),
        );
        _memoryWatermarks[profileId] = wm;
        return wm;
      }
    } catch (e) {
      debugPrint('CloudAutoSyncCoordinator: filigran okuma uyarısı: $e');
      return _memoryWatermarks[profileId];
    }
    return null;
  }

  static bool isRemoteNewer({
    required CloudBackupProfileInfo candidate,
    required CloudSyncWatermark? watermark,
    required String gmail,
    required String profileId,
  }) {
    if (watermark == null ||
        watermark.gmail != gmail ||
        watermark.profileId != profileId) {
      return true;
    }
    final remoteMod = candidate.modifiedTime?.toUtc();
    if (remoteMod == null) return false;
    final knownMod = watermark.remoteModifiedAtUtc?.toUtc();
    if (knownMod == null) return true;

    if (remoteMod.isAfter(knownMod.add(const Duration(seconds: 2)))) {
      return true;
    }
    if (remoteMod.isBefore(knownMod.subtract(const Duration(seconds: 2)))) {
      return false;
    }
    return candidate.sizeBytes > 0 &&
        watermark.remoteSizeBytes != null &&
        candidate.sizeBytes != watermark.remoteSizeBytes;
  }

  void configurePeriodicTimer({
    required bool enabled,
    required int minutes,
    required VoidCallback onTick,
  }) {
    _periodicTimer?.cancel();
    _periodicTimer = null;
    if (!enabled) return;
    _periodicTimer = Timer.periodic(
      Duration(minutes: CloudSyncIntervalPresets.normalize(minutes)),
      (_) => onTick(),
    );
  }

  void dispose() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  Future<CloudAutoPullCheckResult> checkAndPullIfNewer({
    required String trigger,
    bool isEmployeePortalOnly = false,
    bool forceCheck = false,
  }) {
    final existing = _inFlightCheck;
    if (existing != null) return existing;
    final run = _performCheckAndPullIfNewer(
      trigger: trigger,
      isEmployeePortalOnly: isEmployeePortalOnly,
      forceCheck: forceCheck,
    );
    _inFlightCheck = run;
    return run.whenComplete(() {
      if (identical(_inFlightCheck, run)) _inFlightCheck = null;
    });
  }

  Future<CloudAutoPullCheckResult> _performCheckAndPullIfNewer({
    required String trigger,
    bool isEmployeePortalOnly = false,
    bool forceCheck = false,
  }) async {
    try {
      final settings = _syncService.db.getCompanySettings();
      final gmail = settings.syncGmailAccount.trim().toLowerCase();
      final profileId = GoogleDriveSyncService.normalizeCloudProfileId(
        settings.cloudProfileId,
      );
      if (gmail.isEmpty && settings.syncFolderPath.trim().isEmpty) {
        return const CloudAutoPullCheckResult(
          outcome: CloudAutoPullOutcome.skippedDisconnected,
          message: 'Bağlı bulut hesabı veya Drive klasörü yok.',
        );
      }

      final hasExplicitFolder = settings.syncFolderPath.trim().isNotEmpty;
      if (_syncService.isCloudApiBlockedByTestBinding && !hasExplicitFolder) {
        return const CloudAutoPullCheckResult(
          outcome: CloudAutoPullOutcome.noRemoteBackup,
          message: 'Test ortamında canlı bulut ağı atlandı.',
        );
      }

      final currentToken = (await _syncService.getAccessToken() ?? '').trim();
      final hasOAuthToken = currentToken.startsWith('ya29.');
      final includeLocalMirrors = hasExplicitFolder || !hasOAuthToken;

      final backups = await _syncService.listAvailableCloudBackups(
        includeLocalMirrors: includeLocalMirrors,
      );
      final candidates = backups
          .where((b) => b.profileId == profileId && b.source != 'Yerel Yedek')
          .toList(growable: false);
      if (candidates.isEmpty) {
        return const CloudAutoPullCheckResult(
          outcome: CloudAutoPullOutcome.noRemoteBackup,
          message: 'Bulutta bu profil için yedek bulunamadı.',
        );
      }

      final candidate = _pickPreferredCandidate(candidates);
      final watermark = await _loadWatermark(profileId);
      if (!forceCheck &&
          !isRemoteNewer(
            candidate: candidate,
            watermark: watermark,
            gmail: gmail,
            profileId: profileId,
          )) {
        return CloudAutoPullCheckResult(
          outcome: CloudAutoPullOutcome.alreadyUpToDate,
          remoteModifiedAt: candidate.modifiedTime,
          message: 'Yerel veritabanı buluttaki yedek ile güncel.',
        );
      }

      final fromCloudApi = candidate.source == 'Google Drive Bulut';
      final res = await _syncService.restoreFromCloud(
        profileId: profileId,
        mode: CloudRestoreMode.merge,
        isEmployeePortalOnly: isEmployeePortalOnly,
        cloudOnly: fromCloudApi,
        skipDriveFolderFallback: fromCloudApi,
      );
      if (res.status.stage == DriveSyncStage.error || res.summary == null) {
        return CloudAutoPullCheckResult(
          outcome: CloudAutoPullOutcome.skippedError,
          remoteModifiedAt: candidate.modifiedTime,
          message: res.status.message,
        );
      }

      final syncedWatermark = CloudSyncWatermark(
        gmail: gmail,
        profileId: profileId,
        remoteModifiedAtUtc:
            candidate.modifiedTime?.toUtc() ?? DateTime.now().toUtc(),
        remoteSizeBytes: candidate.sizeBytes > 0
            ? candidate.sizeBytes
            : res.status.syncedBytes,
        lastHash: res.status.lastHash,
        lastExportedAtIso: res.summary?.exportedAtIso,
        updatedAtUtc: DateTime.now().toUtc(),
      );
      _memoryWatermarks[profileId] = syncedWatermark;
      await persistWatermark(_secureStorage, syncedWatermark);

      final updatedStatus = res.status.copyWith(
        lastOperation:
            trigger == 'startup' ? 'startup_auto_pull' : 'periodic_auto_pull',
        message: trigger == 'startup'
            ? 'Açılışta buluttan güncel yedek otomatik çekildi (${res.summary!.toTurkishSummary()})'
            : 'Otomatik senkronizasyon: buluttan güncel yedek çekildi (${res.summary!.toTurkishSummary()})',
      );
      return CloudAutoPullCheckResult(
        outcome: CloudAutoPullOutcome.pulledNewer,
        status: updatedStatus,
        summary: res.summary,
        remoteModifiedAt: candidate.modifiedTime,
        message: updatedStatus.message,
      );
    } catch (e) {
      debugPrint('CloudAutoSyncCoordinator: bulut kontrol uyarısı: $e');
      return CloudAutoPullCheckResult(
        outcome: CloudAutoPullOutcome.skippedError,
        message: 'Bulut kontrolü atlandı: $e',
      );
    }
  }

  static CloudBackupProfileInfo _pickPreferredCandidate(
    List<CloudBackupProfileInfo> candidates,
  ) {
    final sorted = candidates.toList()
      ..sort((a, b) {
        final aIsCloud = a.source == 'Google Drive Bulut' ? 1 : 0;
        final bIsCloud = b.source == 'Google Drive Bulut' ? 1 : 0;
        if (aIsCloud != bIsCloud) return bIsCloud.compareTo(aIsCloud);
        final am = a.modifiedTime;
        final bm = b.modifiedTime;
        if (am == null && bm == null) return 0;
        if (am == null) return 1;
        if (bm == null) return -1;
        return bm.compareTo(am);
      });
    return sorted.first;
  }
}
