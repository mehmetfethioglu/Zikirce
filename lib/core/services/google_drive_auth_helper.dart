import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/pref_utils.dart';
import '../utils/secure_storage_helper.dart';
import 'google_oauth_constants.dart';

/// Google Drive bulut yedek bilgisi modeli
class CloudBackupInfo {
  final String fileId;
  final String fileName;
  final String? revisionId;
  final DateTime modifiedTime;
  final String deviceName;
  final String displayName;
  final int? streakCount;
  final int? zikirCount;
  final int? sizeBytes;
  final bool isLocal;
  final String? localFilePath;

  CloudBackupInfo({
    required this.fileId,
    required this.fileName,
    this.revisionId,
    required this.modifiedTime,
    required this.deviceName,
    required this.displayName,
    this.streakCount,
    this.zikirCount,
    this.sizeBytes,
    this.isLocal = false,
    this.localFilePath,
  });
}

class GoogleDriveBackupPrefsHelper {
  final String? sessionId;

  const GoogleDriveBackupPrefsHelper(this.sessionId);

  bool get isDefaultSession => sessionId == null || sessionId == 'default_user';

  String sKey(String baseKey) =>
      isDefaultSession ? baseKey : '${baseKey}_$sessionId';

  Future<void> setString(
      SharedPreferences prefs, String key, String value) async {
    await prefs.setString(sKey(key), value);
    if (isDefaultSession) await prefs.setString(key, value);
  }

  Future<void> setInt(SharedPreferences prefs, String key, int value) async {
    await prefs.setInt(sKey(key), value);
    if (isDefaultSession) await prefs.setInt(key, value);
  }

  Future<void> setDouble(
      SharedPreferences prefs, String key, double value) async {
    await prefs.setDouble(sKey(key), value);
    if (isDefaultSession) await prefs.setDouble(key, value);
  }

  Future<void> setBool(SharedPreferences prefs, String key, bool value) async {
    await prefs.setBool(sKey(key), value);
    if (isDefaultSession) await prefs.setBool(key, value);
  }

  static int parseInt(dynamic value, [int defaultValue = 0]) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
      final doubleParsed = double.tryParse(value.trim());
      if (doubleParsed != null) return doubleParsed.toInt();
    }
    return defaultValue;
  }

  static int? tryParseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      final parsed = int.tryParse(trimmed);
      if (parsed != null) return parsed;
      final doubleParsed = double.tryParse(trimmed);
      if (doubleParsed != null) return doubleParsed.toInt();
    }
    return null;
  }

  static double parseDouble(dynamic value, [double defaultValue = 0.0]) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? defaultValue;
    return defaultValue;
  }

  static bool parseBool(dynamic value, [bool defaultValue = false]) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase().trim();
      if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      if (lower == 'false' || lower == '0' || lower == 'no') return false;
    }
    return defaultValue;
  }
}

class GoogleDriveAuthHelper {
  static const String tokenEndpoint = 'https://oauth2.googleapis.com/token';
  static const String accessTokenKey = 'GoogleDrive_AccessToken';
  static const String refreshTokenKey = 'GoogleDrive_RefreshToken';
  static const String tokenExpiryKey = 'GoogleDrive_TokenExpiry';
  static const String grantedScopesKey = GoogleOAuthConstants.grantedScopesKey;
  static const String userEmailKey = 'GoogleDrive_UserEmail';
  static const String userNameKey = 'GoogleDrive_UserName';
  static const String lastBackupTicksKey = 'LastGoogleDriveBackupTicks';
  static const String autoBackupEnabledKey = 'IsGoogleDriveAutoBackupEnabled';

  final Dio dio;
  final GoogleDriveBackupPrefsHelper sp;

  const GoogleDriveAuthHelper({required this.dio, required this.sp});

  Future<bool> isSignedIn() async {
    try {
      final token = await getValidAccessToken();
      final prefs = await SharedPreferences.getInstance();
      var email = PrefUtils.getString(prefs, sp.sKey(userEmailKey));
      if (sp.isDefaultSession && email.isEmpty) {
        email = PrefUtils.getString(prefs, userEmailKey);
      }
      return token != null && token.isNotEmpty && email.isNotEmpty;
    } catch (e) {
      debugPrint('[GoogleDriveBackupService] isSignedIn error: $e');
      return false;
    }
  }

  Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    var email = PrefUtils.getStringOrNull(prefs, sp.sKey(userEmailKey));
    if (sp.isDefaultSession && (email == null || email.isEmpty)) {
      email = PrefUtils.getStringOrNull(prefs, userEmailKey);
    }
    return email;
  }

  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    var name = PrefUtils.getStringOrNull(prefs, sp.sKey(userNameKey));
    if (sp.isDefaultSession && (name == null || name.isEmpty)) {
      name = PrefUtils.getStringOrNull(prefs, userNameKey);
    }
    return name;
  }

  Future<String> getLastBackupTimeFormatted() async {
    final prefs = await SharedPreferences.getInstance();
    final millis = PrefUtils.getInt(prefs, sp.sKey(lastBackupTicksKey), 0);
    if (millis == 0) return 'Henüz yedekleme yapılmadı';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Future<bool> isAutoBackupEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return PrefUtils.getBool(prefs, sp.sKey(autoBackupEnabledKey), false);
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(sp.sKey(autoBackupEnabledKey), enabled);
    if (sp.isDefaultSession) {
      await prefs.setBool(autoBackupEnabledKey, enabled);
    }
  }

  Future<void> signOut() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (sp.isDefaultSession) {
        await SecureStorageHelper.delete(accessTokenKey);
        await SecureStorageHelper.delete(refreshTokenKey);
        await SecureStorageHelper.delete('${accessTokenKey}_default_user');
        await SecureStorageHelper.delete('${refreshTokenKey}_default_user');
        await prefs.remove(tokenExpiryKey);
        await prefs.remove(grantedScopesKey);
        await prefs.remove(userEmailKey);
        await prefs.remove(userNameKey);
        await prefs.remove('${tokenExpiryKey}_default_user');
        await prefs.remove('${grantedScopesKey}_default_user');
        await prefs.remove('${userEmailKey}_default_user');
        await prefs.remove('${userNameKey}_default_user');
      } else {
        await SecureStorageHelper.delete(sp.sKey(accessTokenKey));
        await SecureStorageHelper.delete(sp.sKey(refreshTokenKey));
        await prefs.remove(sp.sKey(tokenExpiryKey));
        await prefs.remove(sp.sKey(grantedScopesKey));
        await prefs.remove(sp.sKey(userEmailKey));
        await prefs.remove(sp.sKey(userNameKey));
      }
    } catch (e) {
      debugPrint('[GoogleDriveBackupService] signOut error: $e');
    }
  }

  Future<String?> getValidAccessToken({bool forceRefresh = false}) async {
    try {
      var token = await SecureStorageHelper.read(sp.sKey(accessTokenKey));
      if (sp.isDefaultSession && (token == null || token.isEmpty)) {
        token = await SecureStorageHelper.read(accessTokenKey);
      }
      if (token == null || token.isEmpty) return null;

      final prefs = await SharedPreferences.getInstance();
      if (!forceRefresh) {
        var expiryMs = PrefUtils.getInt(prefs, sp.sKey(tokenExpiryKey), 0);
        if (sp.isDefaultSession && expiryMs == 0) {
          expiryMs = PrefUtils.getInt(prefs, tokenExpiryKey, 0);
        }
        if (DateTime.now().millisecondsSinceEpoch < (expiryMs - 300000)) {
          return token;
        }
      }

      var refreshToken = await SecureStorageHelper.read(sp.sKey(refreshTokenKey));
      if (sp.isDefaultSession && (refreshToken == null || refreshToken.isEmpty)) {
        refreshToken = await SecureStorageHelper.read(refreshTokenKey);
      }
      if (refreshToken == null || refreshToken.isEmpty) return null;
      return await _refreshAccessToken(prefs, refreshToken);
    } catch (e) {
      debugPrint('[GoogleDriveBackupService] getValidAccessToken error: $e');
      return null;
    }
  }

  Future<String?> _refreshAccessToken(
    SharedPreferences prefs,
    String refreshToken,
  ) async {
    try {
      final response = await dio.post(
        tokenEndpoint,
        data: {
          'client_id': GoogleOAuthConstants.clientId,
          'refresh_token': refreshToken,
          'grant_type': 'refresh_token',
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      if (response.statusCode != 200) return null;

      final data = response.data as Map<String, dynamic>;
      final newAccessToken = data['access_token']?.toString() ?? '';
      final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
      final newRefreshToken = data['refresh_token']?.toString();
      final refreshedScope = data['scope']?.toString().trim() ?? '';

      if (sp.isDefaultSession) {
        await SecureStorageHelper.write(accessTokenKey, newAccessToken);
        await SecureStorageHelper.write(
            '${accessTokenKey}_default_user', newAccessToken);
        if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
          await SecureStorageHelper.write(refreshTokenKey, newRefreshToken);
          await SecureStorageHelper.write(
              '${refreshTokenKey}_default_user', newRefreshToken);
        }
      } else {
        await SecureStorageHelper.write(sp.sKey(accessTokenKey), newAccessToken);
        if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
          await SecureStorageHelper.write(
              sp.sKey(refreshTokenKey), newRefreshToken);
        }
      }
      await sp.setInt(
        prefs,
        tokenExpiryKey,
        DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000),
      );
      if (refreshedScope.isNotEmpty) {
        await sp.setString(prefs, grantedScopesKey, refreshedScope);
      }
      return newAccessToken;
    } catch (e) {
      debugPrint('[GoogleDrive] Token refresh error: $e');
      return null;
    }
  }
}
