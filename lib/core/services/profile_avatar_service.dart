import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Dependency Inversion interface for selecting and storing a local profile photo.
abstract interface class ProfileAvatarService {
  Future<String?> pickFromGallery();
  Future<String?> pickFromCamera();
  Future<void> clearSavedAvatar(String? path);
}

class NoopProfileAvatarService implements ProfileAvatarService {
  const NoopProfileAvatarService();

  @override
  Future<String?> pickFromGallery() async => null;

  @override
  Future<String?> pickFromCamera() async => null;

  @override
  Future<void> clearSavedAvatar(String? path) async {}
}

class DeviceProfileAvatarService implements ProfileAvatarService {
  DeviceProfileAvatarService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pickFromGallery() => _pick(ImageSource.gallery);

  @override
  Future<String?> pickFromCamera() => _pick(ImageSource.camera);

  Future<String?> _pick(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null) return null;
      final docsDir = await getApplicationDocumentsDirectory();
      final targetPath =
          '${docsDir.path}${Platform.pathSeparator}cuhela_avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final copied = await File(picked.path).copy(targetPath);
      return copied.path;
    } on Exception catch (error) {
      debugPrint('ProfileAvatarService pick failed ($source): $error');
      return null;
    }
  }

  @override
  Future<void> clearSavedAvatar(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on Exception catch (error) {
      debugPrint('ProfileAvatarService clear failed: $error');
    }
  }
}
