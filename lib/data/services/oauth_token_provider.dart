import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../core/config/cloud_config.dart';
import '../models/cloud_models.dart';

@immutable
class OAuthTokenFetchResult {
  const OAuthTokenFetchResult({
    this.idToken,
    this.cancelled = false,
    this.notConfigured = false,
    this.errorMessage,
  });

  final String? idToken;
  final bool cancelled;
  final bool notConfigured;
  final String? errorMessage;

  bool get isSuccess => idToken != null && idToken!.isNotEmpty;
}

abstract interface class OAuthTokenProvider {
  bool supportsProvider(AuthProviderType provider);
  Future<OAuthTokenFetchResult> fetchIdToken(AuthProviderType provider);
}

class NoopOAuthTokenProvider implements OAuthTokenProvider {
  const NoopOAuthTokenProvider();

  @override
  bool supportsProvider(AuthProviderType provider) => false;

  @override
  Future<OAuthTokenFetchResult> fetchIdToken(AuthProviderType provider) async {
    return const OAuthTokenFetchResult(
      notConfigured: true,
      errorMessage: 'Çevrimdışı test modunda OAuth kapalı.',
    );
  }
}

class DeviceOAuthTokenProvider implements OAuthTokenProvider {
  DeviceOAuthTokenProvider({CloudConfig cloudConfig = CloudConfig.production})
      : _config = cloudConfig;

  final CloudConfig _config;
  Future<void>? _googleInitFuture;

  @override
  bool supportsProvider(AuthProviderType provider) {
    if (kIsWeb) return false;
    return switch (provider) {
      AuthProviderType.google =>
        defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS,
      AuthProviderType.apple =>
        defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS,
    };
  }

  @override
  Future<OAuthTokenFetchResult> fetchIdToken(AuthProviderType provider) {
    return switch (provider) {
      AuthProviderType.google => _fetchGoogleIdToken(),
      AuthProviderType.apple => _fetchAppleIdToken(),
    };
  }

  Future<void> _ensureGoogleInitialized() {
    final existing = _googleInitFuture;
    if (existing != null) return existing;

    final serverId = _config.googleServerClientId.trim();
    final iosId = _config.googleIosClientId.trim();
    final future = GoogleSignIn.instance.initialize(
      clientId: iosId.isEmpty ? null : iosId,
      serverClientId: serverId.isEmpty ? null : serverId,
    );
    _googleInitFuture = future;
    return future.catchError((Object err) {
      _googleInitFuture = null;
      throw err;
    });
  }

  Future<OAuthTokenFetchResult> _fetchGoogleIdToken() async {
    if (!supportsProvider(AuthProviderType.google)) {
      return const OAuthTokenFetchResult(
        errorMessage: 'Bu platformda Google ile Giriş desteklenmiyor.',
      );
    }
    if (!_config.isGoogleSignInConfigured) {
      return const OAuthTokenFetchResult(
        notConfigured: true,
        errorMessage:
            'Google ile Giriş henüz yapılandırılmadı. Kurtarma Kodu ile yedek alabilirsiniz.',
      );
    }

    try {
      await _ensureGoogleInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        return const OAuthTokenFetchResult(
          errorMessage: 'Bu cihazda Google kimlik doğrulama desteklenmiyor.',
        );
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const OAuthTokenFetchResult(
          errorMessage: 'Google kimlik belirteci alınamadı.',
        );
      }
      return OAuthTokenFetchResult(idToken: idToken);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return const OAuthTokenFetchResult(cancelled: true);
      }
      debugPrint('Google sign-in exception: ${error.code} ${error.description}');
      return OAuthTokenFetchResult(
        errorMessage: 'Google girişi tamamlanamadı (${error.code.name}).',
      );
    } on Exception catch (error) {
      debugPrint('Google sign-in failed: $error');
      return const OAuthTokenFetchResult(
        errorMessage: 'Google hesabına bağlanılamadı.',
      );
    }
  }

  Future<OAuthTokenFetchResult> _fetchAppleIdToken() async {
    if (!supportsProvider(AuthProviderType.apple)) {
      return const OAuthTokenFetchResult(
        errorMessage: 'Apple ile Giriş yalnızca iOS ve macOS üzerinde desteklenir.',
      );
    }

    try {
      final available = await SignInWithApple.isAvailable();
      if (!available) {
        return const OAuthTokenFetchResult(
          errorMessage: 'Bu cihazda Apple ile Giriş kullanılamıyor.',
        );
      }
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [AppleIDAuthorizationScopes.email],
      );
      final idToken = credential.identityToken;
      if (idToken == null || idToken.isEmpty) {
        return const OAuthTokenFetchResult(
          errorMessage: 'Apple kimlik belirteci alınamadı.',
        );
      }
      return OAuthTokenFetchResult(idToken: idToken);
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        return const OAuthTokenFetchResult(cancelled: true);
      }
      debugPrint('Apple sign-in exception: ${error.code} ${error.message}');
      return const OAuthTokenFetchResult(
        errorMessage: 'Apple girişi tamamlanamadı.',
      );
    } on Exception catch (error) {
      debugPrint('Apple sign-in failed: $error');
      return const OAuthTokenFetchResult(
        errorMessage: 'Apple hesabına bağlanılamadı.',
      );
    }
  }
}
