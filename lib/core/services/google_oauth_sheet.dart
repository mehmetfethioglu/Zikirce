import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../widgets/google_oauth_sheet_chrome.dart';
import '../widgets/google_oauth_tv_remote_dialog.dart';
import 'google_oauth_constants.dart';
import 'google_oauth_helper.dart';
import 'google_oauth_tv_js_helper.dart';

export 'google_oauth_constants.dart';
export 'google_oauth_helper.dart' show GoogleOAuthHelper;

/// GOOGLE OAUTH SHEET (MOBİL & MASAÜSTÜ ENTEGRASYONU)
class GoogleOAuthSheet extends StatefulWidget {
  final String? sessionId;

  const GoogleOAuthSheet({super.key, this.sessionId});

  static Future<bool> startOAuth(
    BuildContext context, {
    String? sessionId,
  }) async {
    if (GoogleOAuthDesktopFlow.isDesktopPlatform) {
      return await GoogleOAuthDesktopFlow.startDesktopOAuth(
        sessionId: sessionId,
      );
    }
    final result = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      builder: (ctx) => GoogleOAuthSheet(sessionId: sessionId),
    );
    return result ?? false;
  }

  @override
  State<GoogleOAuthSheet> createState() => _GoogleOAuthSheetState();
}

class _GoogleOAuthSheetState extends State<GoogleOAuthSheet> {
  WebViewController? _controller;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isHandlingRedirect = false;
  String _errorMessage = '';
  String _codeVerifier = '';
  String _authUrl = '';

  @override
  void initState() {
    super.initState();
    _initOAuth();
  }

  Future<void> _initOAuth() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _isHandlingRedirect = false;
      _errorMessage = '';
    });

    try {
      _codeVerifier = GoogleOAuthHelper.generateCodeVerifier();
      _authUrl = GoogleOAuthHelper.buildAuthUrl(
        codeChallenge: GoogleOAuthHelper.generateCodeChallenge(_codeVerifier),
        state: GoogleOAuthHelper.generateState(),
      );

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setUserAgent(
          'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Mobile Safari/537.36',
        )
        ..setNavigationDelegate(_createNavigationDelegate());

      await _clearWebViewStorage(controller);
      await controller.loadRequest(Uri.parse(_authUrl));
      if (mounted) setState(() => _controller = controller);
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
          _errorMessage = 'Web görünümü başlatılamadı: $e';
        });
      }
    }
  }

  NavigationDelegate _createNavigationDelegate() {
    return NavigationDelegate(
      onPageStarted: (_) {
        if (mounted) {
          setState(() {
            _isLoading = true;
            _hasError = false;
          });
        }
      },
      onPageFinished: (_) {
        if (mounted) setState(() => _isLoading = false);
        GoogleOAuthTvJsHelper.enhanceForTvRemote(_controller);
      },
      onWebResourceError: (error) {
        if (mounted) {
          setState(() {
            _hasError = true;
            _isLoading = false;
            _errorMessage = error.description;
          });
        }
      },
      onNavigationRequest: (request) {
        final uri = Uri.tryParse(request.url);
        final isRedirect = uri != null &&
            (uri.scheme == 'com.akarworks.zikirce' ||
                request.url.startsWith('com.akarworks.zikirce:') ||
                request.url.startsWith(GoogleOAuthConstants.redirectUri));
        if (isRedirect) {
          _handleRedirect(request.url);
          return NavigationDecision.prevent;
        }
        return NavigationDecision.navigate;
      },
    );
  }

  Future<void> _clearWebViewStorage(WebViewController controller) async {
    try {
      await WebViewCookieManager().clearCookies();
    } catch (e) {
      debugPrint('[google_oauth_sheet.dart] suppressed error: $e');
    }
    try {
      await controller.clearCache();
    } catch (e) {
      debugPrint('[google_oauth_sheet.dart] suppressed error: $e');
    }
  }

  Future<void> _handleRedirect(String url) async {
    if (!mounted || _isHandlingRedirect) return;
    _isHandlingRedirect = true;
    setState(() => _isLoading = true);
    final code = Uri.parse(url).queryParameters['code'];
    if (code == null || code.isEmpty) {
      _isHandlingRedirect = false;
      if (mounted) Navigator.of(context).pop(false);
      return;
    }
    final status = await GoogleOAuthHelper.exchangeAndSaveTokensDetailed(
      code: code,
      codeVerifier: _codeVerifier,
      redirectUri: GoogleOAuthConstants.redirectUri,
      sessionId: widget.sessionId,
    );
    if (!mounted) return;
    if (status == GoogleOAuthExchangeStatus.missingDriveScope) {
      final isTr = Localizations.maybeLocaleOf(context)?.languageCode == 'tr';
      setState(() {
        _hasError = true;
        _isLoading = false;
        _isHandlingRedirect = false;
        _errorMessage = isTr
            ? 'Google Drive yedekleme izinleri işaretlenmedi. "Tekrar Dene"ye basıp Google ekranındaki Drive izin kutucuklarını işaretleyin.'
            : 'Google Drive backup permissions were not checked. Tap Retry and tick the Google Drive permission boxes on Google\'s screen.';
      });
      return;
    }
    Navigator.of(context).pop(status == GoogleOAuthExchangeStatus.success);
  }

  void _reloadOAuthPage() {
    _isHandlingRedirect = false;
    if (_controller == null) {
      _initOAuth();
      return;
    }
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    _controller!.loadRequest(Uri.parse(_authUrl));
  }

  Future<void> _showTvRemoteInputModal() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final result = await showDialog<String>(
      context: context,
      builder: (_) => GoogleOAuthTvRemoteDialog(
        bgColor: isDark ? const Color(0xFF231E1A) : const Color(0xFFFDFBF7),
        textColor: isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27),
        accentColor: const Color(0xFF236B56),
        isDark: isDark,
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await GoogleOAuthTvJsHelper.injectInputAndSubmit(_controller, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1F1A17) : Colors.white;
    final primaryText =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryText =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);
    const accentColor = Color(0xFF2D7D76);

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: [
            GoogleOAuthSheetHeader(
              primaryTextColor: primaryText,
              onRefresh: _reloadOAuthPage,
              onClose: () => Navigator.of(context).pop(false),
            ),
            GoogleOAuthTvControlStrip(
              isDark: isDark,
              accentColor: accentColor,
              primaryTextColor: primaryText,
              onOpenKeyboard: _showTvRemoteInputModal,
              onClickApprove: () =>
                  GoogleOAuthTvJsHelper.clickNextOrApprove(_controller),
              onScrollDown: () => GoogleOAuthTvJsHelper.scrollDown(_controller),
            ),
            if (_isLoading)
              const LinearProgressIndicator(
                backgroundColor: Colors.transparent,
                color: accentColor,
              ),
            Expanded(
              child: _hasError
                  ? GoogleOAuthErrorView(
                      primaryTextColor: primaryText,
                      secondaryTextColor: secondaryText,
                      accentColor: accentColor,
                      errorMessage: _errorMessage,
                      onRetry: _reloadOAuthPage,
                    )
                  : _controller == null
                      ? const Center(
                          child: CircularProgressIndicator(color: accentColor),
                        )
                      : ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: WebViewWidget(controller: _controller!),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
