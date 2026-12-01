import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/google_drive_backup_service.dart';
import '../session/session_providers.dart';
import 'database_provider.dart';

/// Google Drive yedekleme servis sağlayıcısı (DIP — servis dosyasından ayrıştırıldı).
final googleDriveBackupServiceProvider =
    Provider<GoogleDriveBackupService>((ref) {
  final db = ref.watch(databaseProvider);
  final activeSession = ref.watch(activeSessionProvider);
  return GoogleDriveBackupService(db: db, sessionId: activeSession.id);
});
