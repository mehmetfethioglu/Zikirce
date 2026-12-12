import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'cloud_sync_models.dart';
import 'google_oauth_credential_store.dart';
import 'google_oauth_loopback_html.dart';

class _PkceLoopbackState {
  String clientId;
  String clientSecret;
  final int port;
  final String redirectUri, verifier, challenge, oauthState, loginHintEmail;
  final List<String> extraScopes;
  final Timer timer;
  final Completer<BrowserGoogleSignInResult> completer;

  _PkceLoopbackState({
    required this.clientId,
    required this.clientSecret,
    required this.port,
    required this.redirectUri,
    required this.verifier,
    required this.challenge,
    required this.oauthState,
    required this.loginHintEmail,
    required this.extraScopes,
    required this.timer,
    required this.completer,
  });
}

class GoogleOAuthBrowserFlow {
  static const int preferredLoopbackPort = 43821;

  final GoogleOAuthCredentialStore credentialStore;
  final void Function(String warning)? onWarning;

  GoogleOAuthBrowserFlow({required this.credentialStore, this.onWarning});

  Future<({String clientId, String clientSecret})> _resolveInteractiveClientCredentials(
    String? customClientId,
    String? customClientSecret,
  ) async {
    var activeClientId = (customClientId ?? '').trim();
    var activeClientSecret = (customClientSecret ?? '').trim();
    if (activeClientId.isNotEmpty || activeClientSecret.isNotEmpty) {
      await credentialStore.saveOAuthClientCredentials(
        clientId: activeClientId,
        clientSecret: activeClientSecret,
      );
    }
    if (activeClientId.isEmpty) activeClientId = await credentialStore.getSavedOAuthClientId();
    if (activeClientSecret.isEmpty) activeClientSecret = await credentialStore.getSavedOAuthClientSecret();
    return (clientId: activeClientId, clientSecret: activeClientSecret);
  }

  Future<BrowserGoogleSignInResult> startInteractiveBrowserGoogleSignIn({
    String? loginHintEmail,
    String? customClientId,
    String? customClientSecret,
    Duration timeout = const Duration(seconds: 120),
    List<String> extraScopes = const <String>[],
  }) async {
    HttpServer? server;
    try {
      final creds = await _resolveInteractiveClientCredentials(customClientId, customClientSecret);
      server = await _bindLoopbackServer();
      final port = server.port;
      final verifier = generatePkceCodeVerifier();
      final challenge = generatePkceCodeChallenge(verifier);
      final hasDirectPkce = creds.clientId.isNotEmpty && creds.clientSecret.isNotEmpty;
      final loginUrl = Uri(
        scheme: 'http',
        host: '127.0.0.1',
        port: port,
        path: hasDirectPkce ? '/start_pkce' : '/login',
        queryParameters: hasDirectPkce && (loginHintEmail ?? '').trim().isNotEmpty
            ? <String, String>{'email': loginHintEmail!.trim()}
            : null,
      ).toString();
      final completer = Completer<BrowserGoogleSignInResult>();
      final timer = Timer(timeout, () {
        if (!completer.isCompleted) {
          completer.complete(const BrowserGoogleSignInResult(success: false, message: 'Tarayıcıda Google OAuth 2.0 girişi zaman aşımına uğradı (120 sn).'));
        }
      });
      final state = _PkceLoopbackState(
        clientId: creds.clientId, clientSecret: creds.clientSecret, port: port,
        redirectUri: 'http://127.0.0.1:$port/oauth2callback', verifier: verifier, challenge: challenge,
        oauthState: generatePkceCodeVerifier(), loginHintEmail: (loginHintEmail ?? '').trim(),
        extraScopes: extraScopes, timer: timer, completer: completer,
      );
      server.listen((req) => _handleRequest(req, state));
      if (!await _openSystemBrowser(loginUrl)) {
        timer.cancel();
        return BrowserGoogleSignInResult(
          success: false,
          message: 'Sistem tarayıcısı otomatik açılamadı. Lütfen tarayıcıda $loginUrl adresini açın veya doğrudan OAuth anahtarı girin.',
        );
      }
      return await completer.future;
    } catch (e) {
      return BrowserGoogleSignInResult(success: false, message: 'Yerel OAuth 2.0 sunucusu başlatılamadı: $e');
    } finally {
      try {
        await server?.close(force: true);
      } catch (e) {
        onWarning?.call(e.toString());
        debugPrint('GoogleDriveSyncService: Loopback server kapatma uyarısı: $e');
      }
    }
  }

  Future<HttpServer> _bindLoopbackServer() async {
    try {
      return await HttpServer.bind(InternetAddress.loopbackIPv4, preferredLoopbackPort);
    } catch (e) {
      debugPrint('GoogleDriveSyncService: Tercih edilen port ($preferredLoopbackPort) meşgul: $e');
      return HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    }
  }

  Future<void> _writeHtml(HttpRequest request, int statusCode, String html) async {
    request.response.statusCode = statusCode;
    request.response.headers.contentType = ContentType('text', 'html', charset: 'utf-8');
    request.response.write(html);
    await request.response.close();
  }

  Future<void> _sendResult(
    HttpRequest request,
    int statusCode,
    bool success,
    String title,
    String detail,
  ) =>
      _writeHtml(
        request,
        statusCode,
        buildResultHtml(success: success, title: title, detail: detail),
      );

  void _completeIfOpen(_PkceLoopbackState state, BrowserGoogleSignInResult result) {
    if (state.completer.isCompleted) return;
    state.timer.cancel();
    state.completer.complete(result);
  }

  Future<void> _handleRequest(HttpRequest request, _PkceLoopbackState state) async {
    final path = request.uri.path;
    if (path == '/login' || path == '/') {
      return _writeHtml(
        request,
        HttpStatus.ok,
        buildLoopbackLoginHtml(
          port: state.port,
          loginHintEmail: state.loginHintEmail,
          customClientId: state.clientId,
          customClientSecret: state.clientSecret,
          pkceCodeChallenge: state.challenge,
        ),
      );
    }
    if (path == '/start_pkce') return _handleStartPkce(request, state);
    if (path == '/oauth2callback') return _handleOAuthCallback(request, state);
    if (path == '/callback') return _handleTokenCallback(request, state);
    if (path == '/cancel') {
      await _sendResult(
        request,
        HttpStatus.ok,
        false,
        'İşlem İptal Edildi',
        'Google girişi kullanıcı tarafından iptal edildi.',
      );
      _completeIfOpen(
        state,
        const BrowserGoogleSignInResult(success: false, message: 'Tarayıcıdaki Google girişi iptal edildi.'),
      );
      return;
    }
    request.response.statusCode = HttpStatus.notFound;
    await request.response.close();
  }

  Future<void> _handleStartPkce(HttpRequest request, _PkceLoopbackState state) async {
    final cid = (request.uri.queryParameters['client_id'] ?? state.clientId).trim();
    final csec = (request.uri.queryParameters['client_secret'] ?? state.clientSecret).trim();
    final hint = (request.uri.queryParameters['email'] ?? state.loginHintEmail).trim();
    if (cid.isNotEmpty && (cid != state.clientId || (csec.isNotEmpty && csec != state.clientSecret))) {
      state.clientId = cid;
      if (csec.isNotEmpty) state.clientSecret = csec;
      await credentialStore.saveOAuthClientCredentials(
        clientId: state.clientId,
        clientSecret: state.clientSecret,
      );
    }
    if (state.clientId.isEmpty) {
      return _sendResult(
        request,
        HttpStatus.badRequest,
        false,
        'Google Cloud OAuth 2.0 Client ID Eksik',
        'Lütfen Google Cloud Console üzerinden oluşturduğunuz Masaüstü/Web OAuth 2.0 Client ID değerini girin veya Yöntem 2\'yi kullanın.',
      );
    }
    final requestedScopes = <String>{
      'openid',
      'email',
      'profile',
      'https://www.googleapis.com/auth/drive.file',
      ...state.extraScopes.map((s) => s.trim()).where((s) => s.isNotEmpty),
    }.join(' ');
    final authUri = Uri.parse('https://accounts.google.com/o/oauth2/v2/auth').replace(
      queryParameters: <String, String>{
        'client_id': state.clientId,
        'redirect_uri': state.redirectUri,
        'response_type': 'code',
        'scope': requestedScopes,
        'code_challenge': state.challenge,
        'code_challenge_method': 'S256',
        'state': state.oauthState,
        'access_type': 'offline',
        'prompt': 'select_account consent',
        if (state.extraScopes.isNotEmpty) 'include_granted_scopes': 'true',
        if (hint.isNotEmpty) 'login_hint': hint,
      },
    );
    request.response.statusCode = HttpStatus.found;
    request.response.headers.set(HttpHeaders.locationHeader, authUri.toString());
    await request.response.close();
  }

  Future<void> _handleOAuthCallback(HttpRequest request, _PkceLoopbackState state) async {
    final authCode = (request.uri.queryParameters['code'] ?? '').trim();
    final returnedState = (request.uri.queryParameters['state'] ?? '').trim();
    final oauthErr = (request.uri.queryParameters['error'] ?? '').trim();
    if (oauthErr.isNotEmpty) {
      return _sendResult(
        request,
        HttpStatus.badRequest,
        false,
        'Google OAuth Yetkilendirme Hatası ($oauthErr)',
        'Google OAuth 2.0 yetkilendirmesi tamamlanamadı: $oauthErr. Lütfen Google Cloud Console Test Kullanıcıları (Test Users) listesine e-postanızı eklediğinizden emin olun.',
      );
    }
    if (authCode.isNotEmpty && state.clientId.isNotEmpty) {
      if (returnedState != state.oauthState) {
        return _sendResult(
          request,
          HttpStatus.badRequest,
          false,
          'Google OAuth 2.0 Güvenlik Doğrulaması Başarısız',
          'OAuth 2.0 CSRF state parametresi eşleşmedi. Güvenliğiniz için oturum açma isteği reddedildi.',
        );
      }
      final exchange = await credentialStore.exchangeAuthorizationCode(
        code: authCode,
        clientId: state.clientId,
        clientSecret: state.clientSecret.isEmpty ? null : state.clientSecret,
        codeVerifier: state.verifier,
        redirectUri: state.redirectUri,
      );
      if (exchange.accessToken.isEmpty) {
        return _sendResult(
          request,
          HttpStatus.unauthorized,
          false,
          'Google OAuth 2.0 Kod Takası Başarısız',
          exchange.error,
        );
      }
      final verification = await credentialStore.verifyGoogleAccessToken(exchange.accessToken);
      final resolvedEmail = verification.email.isNotEmpty ? verification.email : state.loginHintEmail;
      await _sendResult(
        request,
        HttpStatus.ok,
        true,
        'Google Hesabı Doğrulandı ve Hasibu\'da Oturum Açıldı',
        'Hesap: ${resolvedEmail.isEmpty ? verification.displayName : resolvedEmail}. Bu Edge sekmesini kapatıp Hasibu uygulamasına dönebilirsiniz.',
      );
      _completeIfOpen(
        state,
        BrowserGoogleSignInResult(
          success: true,
          accessToken: exchange.accessToken,
          refreshToken: exchange.refreshToken,
          email: resolvedEmail,
          displayName: verification.displayName,
          message: 'Google OAuth 2.0 PKCE oturumu açıldı (${resolvedEmail.isEmpty ? "Google" : resolvedEmail}).',
        ),
      );
      return;
    }
    await _writeHtml(request, HttpStatus.ok, buildFragmentExtractorHtml(state.port));
  }

  Future<void> _handleTokenCallback(HttpRequest request, _PkceLoopbackState state) async {
    final rawToken = (request.uri.queryParameters['access_token'] ?? '').trim();
    final hintEmail = (request.uri.queryParameters['email'] ?? state.loginHintEmail).trim();
    if (rawToken.isEmpty) {
      return _sendResult(
        request,
        HttpStatus.badRequest,
        false,
        'Google OAuth Anahtarı Alınamadı',
        'Lütfen Google OAuth 2.0 erişim anahtarını (ya29...) girerek tekrar deneyin.',
      );
    }
    final verification = await credentialStore.verifyGoogleAccessToken(rawToken);
    if (!verification.isValid) {
      return _sendResult(
        request,
        HttpStatus.unauthorized,
        false,
        'Google API Doğrulaması Başarısız',
        verification.errorMessage,
      );
    }
    final resolvedEmail = verification.email.isNotEmpty ? verification.email : hintEmail;
    await _sendResult(
      request,
      HttpStatus.ok,
      true,
      'Google Hesabı Doğrulandı ve Hasibu\'ya Bağlandı',
      'Hesap: ${resolvedEmail.isEmpty ? verification.displayName : resolvedEmail}. Bu tarayıcı sekmesini kapatıp Hasibu uygulamasına dönebilirsiniz.',
    );
    _completeIfOpen(
      state,
      BrowserGoogleSignInResult(
        success: true,
        accessToken: rawToken,
        email: resolvedEmail,
        displayName: verification.displayName,
        message: 'Google OAuth 2.0 doğrulaması başarılı (${resolvedEmail.isEmpty ? "Google Drive" : resolvedEmail}).',
      ),
    );
  }

  static Future<bool> _openSystemBrowser(String url) async {
    try {
      final parsed = Uri.tryParse(url);
      if (parsed == null || (parsed.scheme != 'https' && parsed.scheme != 'http')) return false;
      if (Platform.isWindows) {
        for (final edgePath in const <String>[
          r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
          r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
        ]) {
          if (File(edgePath).existsSync()) {
            await Process.start(edgePath, <String>[parsed.toString()]);
            return true;
          }
        }
        return (await Process.run('rundll32', <String>['url.dll,FileProtocolHandler', parsed.toString()])).exitCode == 0;
      }
      if (Platform.isMacOS) return (await Process.run('open', <String>[parsed.toString()])).exitCode == 0;
      if (Platform.isLinux) return (await Process.run('xdg-open', <String>[parsed.toString()])).exitCode == 0;
    } catch (e) {
      debugPrint('GoogleDriveSyncService: _openSystemBrowser hatası: $e');
    }
    return false;
  }
}
