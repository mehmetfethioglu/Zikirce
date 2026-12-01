import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class AccountSwitcherRepository {
  static Future<({String email, String name, String avatar})>
      readCloudSessionProfile(String tempSessionId) async {
    final sp = await SharedPreferences.getInstance();
    final email = sp.getString('GoogleDrive_UserEmail_$tempSessionId') ??
        sp.getString('GoogleDrive_UserEmail') ??
        'Google Kullanıcısı';
    final name = sp.getString('GoogleDrive_UserName_$tempSessionId') ??
        sp.getString('GoogleDrive_UserName') ??
        email.split('@').first;
    final avatar = sp.getString('UserProfileImage_$tempSessionId') ??
        sp.getString('avatar_$tempSessionId') ??
        'assets/images/avatar_male_1.png';
    return (email: email, name: name, avatar: avatar);
  }

  static Future<String> saveCustomAvatarFile(String sourcePath) async {
    final sourceFile = File(sourcePath);
    final docDir = await getApplicationDocumentsDirectory();
    final ext = p.extension(sourceFile.path);
    final targetPath = p.join(
      docDir.path,
      'profile_custom_${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    await sourceFile.copy(targetPath);
    return targetPath;
  }
}
