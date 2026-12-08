import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../lobby/domain/medrese_library_models.dart';
import '../data/runner_3d_asset_server.dart';
import '../domain/runner_3d_bridge_models.dart';
import 'runner_3d_bridge_handle.dart';

export 'runner_3d_bridge_handle.dart';

/// Enables the hardware-accelerated Three.js 3D WebView runner on Android/iOS
/// runtime builds while keeping headless widget/unit tests fast & dependency-free.
final runner3dEnabledProvider = Provider<bool>(
  (ref) =>
      !kIsWeb &&
      (Platform.isAndroid || Platform.isIOS) &&
      !Platform.environment.containsKey('FLUTTER_TEST'),
);

/// Full-bleed WebGL2 Three.js viewport backed by a resilient offline loopback asset server.
class Runner3dWebView extends StatefulWidget {
  const Runner3dWebView({
    super.key,
    required this.bridgeHandle,
    required this.onHudUpdate,
    required this.onEvent,
    required this.onFinished,
    this.onLibraryEvent,
    this.onUnavailable,
  });

  final Runner3dBridgeHandle bridgeHandle;
  final ValueChanged<Runner3dHudSnapshot> onHudUpdate;
  final ValueChanged<String> onEvent;
  final ValueChanged<Runner3dHudSnapshot> onFinished;
  final ValueChanged<MedreseLibraryBridgeEvent>? onLibraryEvent;
  final VoidCallback? onUnavailable;

  @override
  State<Runner3dWebView> createState() => _Runner3dWebViewState();
}

class _Runner3dWebViewState extends State<Runner3dWebView>
    with WidgetsBindingObserver {
  final Runner3dAssetServer _server = Runner3dAssetServer();
  WebViewController? _controller;
  Timer? _watchdogTimer;
  bool _sceneReady = false;
  int _recoveryAttempts = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_boot());
  }

  void _armWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer(const Duration(seconds: 12), () {
      if (!mounted || _sceneReady) return;
      unawaited(_recoverOrFallback());
    });
  }

  Future<void> _boot() async {
    try {
      final uri = await _server.start();
      if (!mounted) return;

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF0C1F27))
        ..setNavigationDelegate(
          NavigationDelegate(
            onWebResourceError: (WebResourceError error) {
              if (error.isForMainFrame == true) {
                unawaited(_recoverOrFallback());
              }
            },
            onHttpError: (HttpResponseError error) {
              if (error.request?.uri.host == '127.0.0.1' &&
                  (error.response?.statusCode ?? 500) >= 500) {
                unawaited(_recoverOrFallback());
              }
            },
          ),
        )
        ..addJavaScriptChannel(
          'CuhelaBridge',
          onMessageReceived: _handleBridgeMessage,
        )
        ..loadRequest(uri);

      widget.bridgeHandle.attachController(controller);
      _armWatchdog();
      if (!mounted) return;
      setState(() => _controller = controller);
    } catch (_) {
      widget.onUnavailable?.call();
    }
  }

  void _handleBridgeMessage(JavaScriptMessage msg) {
    final parsed = Runner3dBridgeParser.tryParse(msg.message);
    if (parsed == null || !mounted) return;
    switch (parsed.kind) {
      case Runner3dBridgeKind.ready:
        _watchdogTimer?.cancel();
        _recoveryAttempts = 0;
        widget.bridgeHandle.markReady();
        if (mounted) setState(() => _sceneReady = true);
      case Runner3dBridgeKind.hud:
        if (parsed.snapshot != null) {
          widget.onHudUpdate(parsed.snapshot!);
        }
      case Runner3dBridgeKind.event:
        if (parsed.eventName != null) {
          widget.onEvent(parsed.eventName!);
        }
      case Runner3dBridgeKind.finished:
        if (parsed.snapshot != null) {
          widget.onFinished(parsed.snapshot!);
        }
      case Runner3dBridgeKind.contextLost:
        widget.bridgeHandle.markUnready();
        unawaited(_recoverOrFallback());
      case Runner3dBridgeKind.libraryEvent:
        if (parsed.libraryEvent != null) {
          widget.onLibraryEvent?.call(parsed.libraryEvent!);
        }
    }
  }

  Future<void> _recoverOrFallback() async {
    if (!mounted) return;
    if (_recoveryAttempts >= 2) {
      _watchdogTimer?.cancel();
      widget.onUnavailable?.call();
      return;
    }
    _recoveryAttempts += 1;
    widget.bridgeHandle.markUnready();
    setState(() => _sceneReady = false);
    try {
      final freshUri = await _server.restart();
      final ctrl = _controller;
      if (!mounted || ctrl == null) return;
      _armWatchdog();
      await ctrl.loadRequest(freshUri);
    } catch (_) {
      widget.onUnavailable?.call();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Never invoke evaluateJavaScript while iOS WKWebView is suspending;
    // visibilitychange/pagehide in runner_game.js pause Three.js locally.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      widget.bridgeHandle.setBackgrounded(true);
    } else if (state == AppLifecycleState.resumed) {
      widget.bridgeHandle.setBackgrounded(false);
      if (!_server.isRunning || !_sceneReady) {
        unawaited(_recoverOrFallback());
      }
    }
  }

  @override
  void dispose() {
    _watchdogTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.bridgeHandle.detach();
    unawaited(_server.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF0C1F27)),
        if (ctrl != null) WebViewWidget(controller: ctrl),
        if (!_sceneReady)
          const IgnorePointer(
            child: Center(
              child: CircularProgressIndicator(
                color: Color(0xFFF2B94B),
                strokeWidth: 2.6,
              ),
            ),
          ),
      ],
    );
  }
}
