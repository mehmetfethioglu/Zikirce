import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/backup_service.dart';

class BackupActionController {
  final Ref _ref;

  const BackupActionController(this._ref);

  Future<String?> createBackup() {
    final db = _ref.read(databaseProvider);
    return BackupService.createBackupFile(db);
  }

  Future<BackupOperationResult> pickAndRestoreBackup() {
    final db = _ref.read(databaseProvider);
    return BackupService.pickAndRestoreBackup(db);
  }
}

final backupActionControllerProvider = Provider<BackupActionController>(
  (ref) => BackupActionController(ref),
);
