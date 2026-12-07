import '../../features/pdks/domain/branch_terminal_models.dart';
import '../database/hasibu_terminals_dao.dart';
import '../security/hasibu_security_service.dart';
import 'google_drive_sync_service.dart';

/// Google Drive AES-256-GCM şifreli çift yönlü şube komut kuyruğu servisi (DIP).
class DriveBranchCommandQueueService implements BranchCommandQueueGateway {
  final GoogleDriveSyncService _driveSync;

  const DriveBranchCommandQueueService(this._driveSync);

  @override
  Future<BranchCommandEnqueueResult> enqueueCommand(
    RemoteBranchCommand command,
  ) async {
    final settings = _driveSync.db.getCompanySettings();
    final profileId = GoogleDriveSyncService.normalizeCloudProfileId(
      settings.cloudProfileId,
    );
    final cleanSlug = GoogleDriveSyncService.normalizeDeviceSlug(
      command.deviceSlug,
    );
    final fileName = GoogleDriveSyncService.branchCommandsFileNameForDevice(
      deviceSlug: cleanSlug,
      profileId: profileId,
    );

    final keySpec = await _driveSync.resolveActiveEncryptionKey(
      profileId: profileId,
    );
    final nowUtc = DateTime.now().toUtc();
    final existing = await _loadCommandsWithKey(
      fileName: fileName,
      workspaceKey: keySpec.key,
    );

    final activeCommands = <RemoteBranchCommand>[
      for (final item in existing)
        if (!item.isExpiredAt(nowUtc) && item.commandId != command.commandId)
          item,
      command,
    ];

    final envelopePayload = <String, dynamic>{
      'schemaVersion': 1,
      'vaultRole': 'branch_commands',
      'cloudProfileId': profileId,
      'deviceSlug': cleanSlug,
      'commands': activeCommands.map((c) => c.toJson()).toList(growable: false),
    };

    final encrypted = await HasibuSecurityService.encryptSyncJsonPayload(
      envelopePayload,
      workspaceKey: keySpec.key,
      vaultRole: 'branch_commands',
      keyMode: keySpec.envelopeKeyMode,
    );

    final upload = await _driveSync.uploadEncryptedAuxiliaryFile(
      fileName: fileName,
      encryptedPayload: encrypted,
    );

    return BranchCommandEnqueueResult(
      queuedRemotely: upload.cloudUploaded,
      savedLocally: upload.mirrorWritten,
      fileName: fileName,
      message: upload.cloudUploaded
          ? '${command.action.label} komutu şifreli Drive kuyruğuna eklendi ($fileName).'
          : upload.mirrorWritten
              ? '${command.action.label} komutu yerel Drive klasörüne yazıldı ($fileName).'
              : '${command.action.label} komutu kuyruğa hazırlandı ($fileName); Drive bağlantısı bekleniyor.',
    );
  }

  @override
  Future<List<RemoteBranchCommand>> loadPendingCommands({
    required String deviceSlug,
  }) async {
    final settings = _driveSync.db.getCompanySettings();
    final profileId = GoogleDriveSyncService.normalizeCloudProfileId(
      settings.cloudProfileId,
    );
    final fileName = GoogleDriveSyncService.branchCommandsFileNameForDevice(
      deviceSlug: deviceSlug,
      profileId: profileId,
    );
    final keySpec = await _driveSync.resolveActiveEncryptionKey(
      profileId: profileId,
    );
    final nowUtc = DateTime.now().toUtc();
    final list = await _loadCommandsWithKey(
      fileName: fileName,
      workspaceKey: keySpec.key,
    );
    return list.where((c) => !c.isExpiredAt(nowUtc)).toList(growable: false);
  }

  @override
  Future<List<BranchCommandResult>> loadLatestResults({
    required int branchId,
  }) async {
    final terminals = _driveSync.db.getTerminalsForBranch(branchId);
    final settings = _driveSync.db.getCompanySettings();
    final profileId = GoogleDriveSyncService.normalizeCloudProfileId(
      settings.cloudProfileId,
    );
    final keySpec = await _driveSync.resolveActiveEncryptionKey(
      profileId: profileId,
    );
    final results = <BranchCommandResult>[];

    for (final term in terminals) {
      if (term.deviceSlug.trim().isEmpty) continue;
      final inboxFile = GoogleDriveSyncService.branchInboxFileNameForDevice(
        deviceSlug: term.deviceSlug,
        profileId: profileId,
      );
      final raw = await _driveSync.downloadEncryptedAuxiliaryFile(
        fileName: inboxFile,
      );
      if (raw == null || raw.trim().isEmpty) continue;
      try {
        final decoded = await HasibuSecurityService.decryptSyncJsonPayload(
          raw,
          workspaceKey: keySpec.key,
          expectedVaultRole: 'branch_inbox',
        );
        final healthJson = decoded['deviceHealth'];
        if (healthJson is Map) {
          _driveSync.db.updateBranchTerminalHealth(
            term.id,
            TerminalHealthSnapshot.fromJson(
              Map<String, dynamic>.from(healthJson),
            ),
          );
        }
        final rawResults = decoded['commandResults'];
        if (rawResults is List) {
          for (final item in rawResults) {
            if (item is Map) {
              results.add(
                BranchCommandResult.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
      } catch (_) {}
    }
    return results;
  }

  Future<List<RemoteBranchCommand>> _loadCommandsWithKey({
    required String fileName,
    required String workspaceKey,
  }) async {
    final raw = await _driveSync.downloadEncryptedAuxiliaryFile(
      fileName: fileName,
    );
    if (raw == null || raw.trim().isEmpty) return const <RemoteBranchCommand>[];
    try {
      final decoded = await HasibuSecurityService.decryptSyncJsonPayload(
        raw,
        workspaceKey: workspaceKey,
        expectedVaultRole: 'branch_commands',
      );
      final rawCmds = decoded['commands'];
      if (rawCmds is! List) return const <RemoteBranchCommand>[];
      return rawCmds
          .whereType<Map>()
          .map((m) => RemoteBranchCommand.fromJson(Map<String, dynamic>.from(m)))
          .toList(growable: false);
    } catch (_) {
      return const <RemoteBranchCommand>[];
    }
  }
}
