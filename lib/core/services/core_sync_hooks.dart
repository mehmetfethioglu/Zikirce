import '../database/app_database.dart';

/// Döngüsüz DAG için çekirdek servis ve donanım bayrağı köprüsü (DIP).
class CoreSyncHooks {
  static bool isHardwareTv = false;

  static void Function(dynamic ref, {Duration delay})?
      onTriggerDebouncedCloudSync;
  static void Function(AppDatabase db, {String? sessionId})?
      onTriggerAutoBackup;
  static Future<void> Function(String sessionId)? onSessionThemeReload;

  static void triggerDebouncedCloudSync(
    dynamic ref, {
    Duration delay = const Duration(seconds: 3),
  }) {
    onTriggerDebouncedCloudSync?.call(ref, delay: delay);
  }

  static void triggerAutoBackup(AppDatabase db, {String? sessionId}) {
    onTriggerAutoBackup?.call(db, sessionId: sessionId);
  }

  static Future<void> reloadThemeForSession(String sessionId) async {
    await onSessionThemeReload?.call(sessionId);
  }
}
