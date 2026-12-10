import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/secure_storage_helper.dart';
import 'google_drive_error_mapper.dart';
import 'google_oauth_constants.dart';

/// Google OAuth token değişimi sonucu.
enum GoogleOAuthExchangeStatus { success, missingDriveScope, failed }

/// Token alışverişi, PKCE ve masaüstü OAuth akış yardımcıları.
class GoogleOAuthHelper {
  static String generateCodeVerifier() {
    final random = Random.secure();
    final values = List<int>.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(values)
        .replaceAll('=', '')
        .replaceAll('+', '-')
        .replaceAll('/', '_');
  }

  static String generateCodeChallenge(String codeVerifier) {
    final bytes = utf8.encode(codeVerifier);
    final digest = sha256.convert(bytes);
    return base64UrlEncode(digest.bytes)
        .replaceAll('=', '')
        .replaceAll('+', '-')
        .replaceAll('/', '_');
  }

  static String generateState() {
    final random = Random.secure();
    return List<int>.generate(16, (_) => random.nextInt(256))
        .map((e) => e.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static String buildAuthUrl({
    required String codeChallenge,
    required String state,
  }) {
    return Uri.parse(GoogleOAuthConstants.authEndpoint).replace(
      queryParameters: {
        'client_id': GoogleOAuthConstants.clientId,
        'redirect_uri': GoogleOAuthConstants.redirectUri,
        'response_type': 'code',
        'scope': GoogleOAuthConstants.driveScope,
        'code_challenge': codeChallenge,
        'code_challenge_method': 'S256',
        'state': state,
        'access_type': 'offline',
        'prompt': 'select_account consent',
      },
    ).toString();
  }

  static Future<bool> exchangeAndSaveTokens({
    required String code,
    required String codeVerifier,
    required String redirectUri,
    String? sessionId,
    Dio? dioClient,
  }) async {
    final status = await exchangeAndSaveTokensDetailed(
      code: code,
      codeVerifier: codeVerifier,
      redirectUri: redirectUri,
      sessionId: sessionId,
      dioClient: dioClient,
    );
    return status == GoogleOAuthExchangeStatus.success;
  }

  static Future<GoogleOAuthExchangeStatus> exchangeAndSaveTokensDetailed({
    required String code,
    required String codeVerifier,
    required String redirectUri,
    String? sessionId,
    Dio? dioClient,
  }) async {
    final ownsDio = dioClient == null;
    final dio = dioClient ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
          ),
        );
    try {
      final response = await dio.post(
        GoogleOAuthConstants.tokenEndpoint,
        data: {
          'code': code,
          'client_id': GoogleOAuthConstants.clientId,
          'code_verifier': codeVerifier,
          'grant_type': 'authorization_code',
          'redirect_uri': redirectUri,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.json,
        ),
      );
      if (response.statusCode != 200) {
        debugPrint(
          '[GoogleOAuth] Token endpoint response error: ${response.statusCode} - ${response.data}',
        );
        return GoogleOAuthExchangeStatus.failed;
      }

      final data = response.data as Map<String, dynamic>;
      final grantedScope = data['scope']?.toString().trim() ?? '';
      if (grantedScope.isNotEmpty &&
          !GoogleDriveErrorMapper.hasRequiredDriveScope(grantedScope)) {
        debugPrint(
          '[GoogleOAuth] Token granted without Drive scope ($grantedScope); rejecting sign-in so user can check Drive permissions.',
        );
        return GoogleOAuthExchangeStatus.missingDriveScope;
      }

      final accessToken = data['access_token']?.toString() ?? '';
      final refreshToken = data['refresh_token']?.toString() ?? '';
      final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
      await _persistTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresIn: expiresIn,
        grantedScope: grantedScope,
        sessionId: sessionId,
      );
      await _fetchAndSaveUserInfo(
        dio: dio,
        accessToken: accessToken,
        sessionId: sessionId,
      );
      return GoogleOAuthExchangeStatus.success;
    } catch (e) {
      if (e is DioException) {
        debugPrint(
          '[GoogleOAuth] Token exchange DioException: ${e.response?.statusCode} - ${e.response?.data}',
        );
      } else {
        debugPrint('[GoogleOAuth] Token exchange error: $e');
      }
      return GoogleOAuthExchangeStatus.failed;
    } finally {
      if (ownsDio) dio.close();
    }
  }

  static Future<void> _persistTokens({
    required String accessToken,
    required String refreshToken,
    required int expiresIn,
    String grantedScope = '',
    String? sessionId,
  }) async {
    final sid = sessionId;
    final isDefault = sid == null || sid.isEmpty || sid == 'default_user';
    if (isDefault) {
      await SecureStorageHelper.write(
        GoogleOAuthConstants.accessTokenKey,
        accessToken,
      );
      await SecureStorageHelper.write(
        '${GoogleOAuthConstants.accessTokenKey}_default_user',
        accessToken,
      );
      if (refreshToken.isNotEmpty) {
        await SecureStorageHelper.write(
          GoogleOAuthConstants.refreshTokenKey,
          refreshToken,
        );
        await SecureStorageHelper.write(
          '${GoogleOAuthConstants.refreshTokenKey}_default_user',
          refreshToken,
        );
      }
    } else {
      await SecureStorageHelper.write(
        '${GoogleOAuthConstants.accessTokenKey}_$sid',
        accessToken,
      );
      if (refreshToken.isNotEmpty) {
        await SecureStorageHelper.write(
          '${GoogleOAuthConstants.refreshTokenKey}_$sid',
          refreshToken,
        );
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final expiryMs = DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000);
    if (isDefault) {
      await prefs.setInt(GoogleOAuthConstants.tokenExpiryKey, expiryMs);
      await prefs.setInt(
        '${GoogleOAuthConstants.tokenExpiryKey}_default_user',
        expiryMs,
      );
      if (grantedScope.isNotEmpty) {
        await prefs.setString(
            GoogleOAuthConstants.grantedScopesKey, grantedScope);
        await prefs.setString(
          '${GoogleOAuthConstants.grantedScopesKey}_default_user',
          grantedScope,
        );
      }
    } else {
      await prefs.setInt('${GoogleOAuthConstants.tokenExpiryKey}_$sid', expiryMs);
      if (grantedScope.isNotEmpty) {
        await prefs.setString(
          '${GoogleOAuthConstants.grantedScopesKey}_$sid',
          grantedScope,
        );
      }
    }
  }

  static Future<void> _fetchAndSaveUserInfo({
    required Dio dio,
    required String accessToken,
    String? sessionId,
  }) async {
    try {
      final userResponse = await dio.get(
        GoogleOAuthConstants.userInfoEndpoint,
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
      if (userResponse.statusCode != 200) return;

      final userData = userResponse.data as Map<String, dynamic>;
      final email = userData['email']?.toString() ?? '';
      final name = userData['name']?.toString() ?? '';
      final prefs = await SharedPreferences.getInstance();
      final sid = sessionId;
      final isDefault = sid == null || sid.isEmpty || sid == 'default_user';
      if (isDefault) {
        await prefs.setString(GoogleOAuthConstants.userEmailKey, email);
        await prefs.setString(GoogleOAuthConstants.userNameKey, name);
        await prefs.setString(
          '${GoogleOAuthConstants.userEmailKey}_default_user',
          email,
        );
        await prefs.setString(
          '${GoogleOAuthConstants.userNameKey}_default_user',
          name,
        );
      } else {
        await prefs.setString('${GoogleOAuthConstants.userEmailKey}_$sid', email);
        await prefs.setString('${GoogleOAuthConstants.userNameKey}_$sid', name);
      }
    } catch (userInfoError) {
      debugPrint('[GoogleOAuth] UserInfo fetch warning: $userInfoError');
    }
  }
}

abstract final class GoogleOAuthDesktopFlow {
  static bool get isDesktopPlatform =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  static Future<bool> startDesktopOAuth({String? sessionId}) async {
    try {
      if (!await WebviewWindow.isWebviewAvailable()) {
        debugPrint('[GoogleOAuth] Desktop webview not available');
        return false;
      }
      final codeVerifier = GoogleOAuthHelper.generateCodeVerifier();
      final authUrl = GoogleOAuthHelper.buildAuthUrl(
        codeChallenge: GoogleOAuthHelper.generateCodeChallenge(codeVerifier),
        state: GoogleOAuthHelper.generateState(),
      );
      final webview = await WebviewWindow.create(
        configuration: const CreateConfiguration(
          windowWidth: 520,
          windowHeight: 720,
          title: 'Google ile Giriş Yap - Zikirce',
          titleBarHeight: 38,
          titleBarTopPadding: 0,
        ),
      );
      final completer = Completer<bool>();
      var handled = false;
      webview.setOnUrlRequestCallback((url) {
        final uri = Uri.tryParse(url);
        final isRedirect = uri != null &&
            (uri.scheme == 'com.akarworks.zikirce' ||
                url.startsWith('com.akarworks.zikirce:') ||
                url.startsWith(GoogleOAuthConstants.redirectUri));
        if (!isRedirect) return true;
        if (!handled) {
          handled = true;
          _completeDesktopRedirect(
            uri: uri,
            webview: webview,
            completer: completer,
            codeVerifier: codeVerifier,
            sessionId: sessionId,
          );
        }
        return false;
      });
      webview.onClose.then((_) {
        if (!handled && !completer.isCompleted) completer.complete(false);
      });
      webview.launch(authUrl);
      return await completer.future;
    } catch (e) {
      debugPrint('[GoogleOAuthDesktop] Error: $e');
      return false;
    }
  }

  static void _completeDesktopRedirect({
    required Uri uri,
    required Webview webview,
    required Completer<bool> completer,
    required String codeVerifier,
    String? sessionId,
  }) {
    final error = uri.queryParameters['error'];
    final code = uri.queryParameters['code'];
    if (error != null || code == null || code.isEmpty) {
      if (error != null) {
        debugPrint('[GoogleOAuthDesktop] OAuth returned error: $error');
      }
      if (!completer.isCompleted) completer.complete(false);
      _closeWebviewSafe(webview);
      return;
    }
    GoogleOAuthHelper.exchangeAndSaveTokens(
      code: code,
      codeVerifier: codeVerifier,
      redirectUri: GoogleOAuthConstants.redirectUri,
      sessionId: sessionId,
    ).then((success) {
      if (!completer.isCompleted) completer.complete(success);
      _closeWebviewSafe(webview);
    }).catchError((err) {
      debugPrint('[GoogleOAuthDesktop] Token exchange failed: $err');
      if (!completer.isCompleted) completer.complete(false);
      _closeWebviewSafe(webview);
    });
  }

  static void _closeWebviewSafe(Webview webview) {
    try {
      webview.close();
    } catch (e) {
      debugPrint('[google_oauth_helper.dart] suppressed error: $e');
    }
  }
}
