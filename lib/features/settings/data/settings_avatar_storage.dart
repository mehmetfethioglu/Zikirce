import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Ayarlar profil avatarı için yerleşik görsel listesi ve yerel dosya depolama yardımcısı.
const List<String> kBuiltInSettingAvatars = <String>[
  'assets/images/avatar_male_1.png',
  'assets/images/avatar_male_2.png',
  'assets/images/avatar_male_3.png',
  'assets/images/avatar_female_1.png',
  'assets/images/avatar_female_2.png',
  'assets/images/avatar_female_3.png',
];

bool isLocalAvatarPath(String imagePath) {
  if (imagePath.isEmpty) return false;
  if (imagePath.startsWith('/') || imagePath.contains(':\\')) return true;
  if (imagePath.startsWith('assets/')) return false;
  return File(imagePath).existsSync();
}

Future<String> copyCustomAvatarToDocuments(String sourcePath) async {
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
