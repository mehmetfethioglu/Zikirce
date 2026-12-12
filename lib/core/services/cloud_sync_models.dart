import 'package:flutter/foundation.dart';

enum DriveSyncStage { idle, syncing, synced, offlineSaved, error }

@immutable
class GoogleTokenVerificationResult {
  final bool isValid;
  final String email;
  final String displayName;
  final String errorMessage;

  const GoogleTokenVerificationResult({
    required this.isValid,
    this.email = '',
    this.displayName = '',
    this.errorMessage = '',
  });
}

enum CloudEncryptionKeyMode {
  accountAuto('Otomatik (Aynı Google Hesabı)'),
  customPassphrase('Özel Bulut Şifreleme Parolası');

  final String label;
  const CloudEncryptionKeyMode(this.label);
}

@immutable
class BrowserGoogleSignInResult {
  final bool success;
  final String accessToken;
  final String refreshToken;
  final String email;
  final String displayName;
  final String message;
  final bool requiresUserLogin;
  final String? suggestedUsername;

  const BrowserGoogleSignInResult({
    required this.success,
    this.accessToken = '',
    this.refreshToken = '',
    this.email = '',
    this.displayName = '',
    required this.message,
    this.requiresUserLogin = false,
    this.suggestedUsername,
  });
}

@immutable
class DriveSyncStatus {
  final DriveSyncStage stage;
  final DateTime? lastSyncTime;
  final String lastDeviceName;
  final String? lastHash;
  final String connectedGmail;
  final String message;
  final bool isCloudApiVerified;
  final bool isDriveFolderMirrored;
  final String syncedFilePath;
  final int syncedBytes;
  final String cloudProfileId;
  final String lastOperation;
  final bool isDecryptionKeyMismatch;

  const DriveSyncStatus({
    this.stage = DriveSyncStage.idle,
    this.lastSyncTime,
    this.lastDeviceName = 'İşyeri Laptop (Merkez)',
    this.lastHash,
    this.connectedGmail = '',
    this.message = 'Senkronizasyona hazır',
    this.isCloudApiVerified = false,
    this.isDriveFolderMirrored = false,
    this.syncedFilePath = '',
    this.syncedBytes = 0,
    this.cloudProfileId = 'default',
    this.lastOperation = '',
    this.isDecryptionKeyMismatch = false,
  });

  bool get isTrulySynced =>
      stage == DriveSyncStage.synced &&
      (isCloudApiVerified || isDriveFolderMirrored);

  DriveSyncStatus copyWith({
    DriveSyncStage? stage,
    DateTime? lastSyncTime,
    String? lastDeviceName,
    String? lastHash,
    String? connectedGmail,
    String? message,
    bool? isCloudApiVerified,
    bool? isDriveFolderMirrored,
    String? syncedFilePath,
    int? syncedBytes,
    String? cloudProfileId,
    String? lastOperation,
    bool? isDecryptionKeyMismatch,
  }) =>
      DriveSyncStatus(
        stage: stage ?? this.stage,
        lastSyncTime: lastSyncTime ?? this.lastSyncTime,
        lastDeviceName: lastDeviceName ?? this.lastDeviceName,
        lastHash: lastHash ?? this.lastHash,
        connectedGmail: connectedGmail ?? this.connectedGmail,
        message: message ?? this.message,
        isCloudApiVerified: isCloudApiVerified ?? this.isCloudApiVerified,
        isDriveFolderMirrored:
            isDriveFolderMirrored ?? this.isDriveFolderMirrored,
        syncedFilePath: syncedFilePath ?? this.syncedFilePath,
        syncedBytes: syncedBytes ?? this.syncedBytes,
        cloudProfileId: cloudProfileId ?? this.cloudProfileId,
        lastOperation: lastOperation ?? this.lastOperation,
        isDecryptionKeyMismatch:
            isDecryptionKeyMismatch ?? this.isDecryptionKeyMismatch,
      );
}

@immutable
class CloudBackupProfileInfo {
  final String profileId;
  final String fileName;
  final String? remoteFileId;
  final DateTime? modifiedTime;
  final int sizeBytes;
  final String source;

  const CloudBackupProfileInfo({
    required this.profileId,
    required this.fileName,
    this.remoteFileId,
    this.modifiedTime,
    this.sizeBytes = 0,
    required this.source,
  });
}

@immutable
class BranchInboxDeviceStatus {
  final String deviceSlug;
  final int branchId;
  final String branchCode;
  final String branchName;
  final String deviceName;
  final String fileName;
  final String? remoteFileId;
  final DateTime? modifiedTime;
  final int logCount;
  final int newlyInsertedCount;
  final int syncedUsersCount;
  final String source;

  const BranchInboxDeviceStatus({
    required this.deviceSlug,
    required this.branchId,
    this.branchCode = '',
    this.branchName = '',
    this.deviceName = '',
    required this.fileName,
    this.remoteFileId,
    this.modifiedTime,
    this.logCount = 0,
    this.newlyInsertedCount = 0,
    this.syncedUsersCount = 0,
    this.source = 'Google Drive Bulut',
  });
}

@immutable
class BranchInboxPullResult {
  final List<BranchInboxDeviceStatus> devices;
  final int totalLogsRead;
  final int totalNewLogsInserted;
  final int totalUsersSynced;
  final List<String> warnings;

  const BranchInboxPullResult({
    this.devices = const <BranchInboxDeviceStatus>[],
    this.totalLogsRead = 0,
    this.totalNewLogsInserted = 0,
    this.totalUsersSynced = 0,
    this.warnings = const <String>[],
  });
}

class MirrorWriteOutcome {
  final bool wroteDriveFolder;
  final String driveFilePath;
  final String localFilePath;
  final int bytesWritten;

  const MirrorWriteOutcome({
    this.wroteDriveFolder = false,
    this.driveFilePath = '',
    this.localFilePath = '',
    this.bytesWritten = 0,
  });

  String get primaryPath =>
      wroteDriveFolder && driveFilePath.isNotEmpty ? driveFilePath : localFilePath;
}

abstract final class CloudSyncSlug {
  static const Map<String, String> _turkishCharFoldMap = <String, String>{
    'ç': 'c', 'Ç': 'c', 'ğ': 'g', 'Ğ': 'g', 'ı': 'i', 'İ': 'i',
    'ö': 'o', 'Ö': 'o', 'ş': 's', 'Ş': 's', 'ü': 'u', 'Ü': 'u',
  };

  static String foldAndSanitize(String? raw, {required String fallback, int maxLength = 32}) {
    if (raw == null) return fallback;
    final buf = StringBuffer();
    for (final rune in raw.trim().runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_turkishCharFoldMap[ch] ?? ch);
    }
    var slug = buf
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^[_-]+|[_-]+$'), '');
    if (slug.length > maxLength) {
      slug = slug.substring(0, maxLength).replaceAll(RegExp(r'^[_-]+|[_-]+$'), '');
    }
    return slug.isEmpty ? fallback : slug;
  }

  static String normalizeProfileId(String? raw) {
    final slug = foldAndSanitize(raw, fallback: 'default', maxLength: 32);
    return (slug == 'default' || slug == 'varsayilan' || slug == 'ana') ? 'default' : slug;
  }

  static String normalizeDeviceSlug(String? raw) =>
      foldAndSanitize(raw, fallback: 'device', maxLength: 40);
}
