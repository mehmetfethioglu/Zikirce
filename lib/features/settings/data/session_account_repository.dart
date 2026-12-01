import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/session/user_session.dart';

abstract final class SessionAccountRepository {
  static Future<String?> readLinkedGoogleEmail(UserSession session) async {
    final sp = await SharedPreferences.getInstance();
    final isDefault = session.id == UserSession.defaultSessionId;
    return sp.getString('GoogleDrive_UserEmail_${session.id}') ??
        (isDefault ? sp.getString('GoogleDrive_UserEmail') : null);
  }

  static Future<String> savePickedAvatarFile({
    required String sourcePath,
    required String sessionId,
  }) async {
    final sourceFile = File(sourcePath);
    final docDir = await getApplicationDocumentsDirectory();
    final ext = p.extension(sourceFile.path);
    final targetPath = p.join(
      docDir.path,
      'profile_${sessionId}_${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    await sourceFile.copy(targetPath);
    return targetPath;
  }
}
