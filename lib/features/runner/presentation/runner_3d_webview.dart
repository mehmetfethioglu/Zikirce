import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/runner_3d_asset_server.dart';
import '../domain/runner_3d_bridge_models.dart';

/// Enables the hardware-accelerated Three.js 3D WebView runner on Android/iOS
/// runtime builds while keeping headless widget/unit tests fast & dependency-free.
final runner3dEnabledProvider = Provider<bool>(
  (ref) =>
      !kIsWeb &&
      (Platform.isAndroid || Platform.isIOS) &&
      !Platform.environment.containsKey('FLUTTER_TEST'),
);

/// Imperative bridge handle for sending lifecycle and run commands into Three.js.
class Runner3dBridgeHandle {
  WebViewController? _controller;
  bool _ready = false;
  (int, int)? _pendingIdle;
  (int, int)? _pendingStart;

  void _attach(WebViewController controller) {
    _controller = controller;
  }

  void _markReady() {
    _ready = true;
    final start = _pendingStart;
    if (start != null) {
      _pendingStart = null;
      _pendingIdle = null;
      startRun(start.$1, start.$2);
      return;
    }
    final idle = _pendingIdle;
    if (idle != null) {
      _pendingIdle = null;
      resetToIdle(idle.$1, idle.$2);
    }
  }

  void _detach() {
    _controller = null;
    _ready = false;
  }

  void startRun(int runSeconds, int startingTotalMeters) {
    if (!_ready || _controller == null) {
      _pendingStart = (runSeconds, startingTotalMeters);
      return;
    }
    unawaited(
      _controller!.runJavaScript(
        'window.CuhelaRunner?.startRun($runSeconds, $startingTotalMeters);',
      ),
    );
  }

  void resetToIdle(int runSeconds, int startingTotalMeters) {
    if (!_ready || _controller == null) {
      _pendingIdle = (runSeconds, startingTotalMeters);
      return;
    }
    unawaited(
      _controller!.runJavaScript(
        'window.CuhelaRunner?.resetToIdle($runSeconds, $startingTotalMeters);',
      ),
    );
  }

  void setPaused(bool paused) {
    if (!_ready || _controller == null) return;
    unawaited(
      _controller!.runJavaScript('window.CuhelaRunner?.setPaused($paused);'),
    );
  }
}

/// Full-bleed WebGL2 Three.js viewport backed by an offline loopback asset server.
class Runner3dWebView extends StatefulWidget {
  const Runner3dWebView({
    super.key,
    required this.bridgeHandle,
    required this.onHudUpdate,
    required this.onEvent,
    required this.onFinished,
  });

  final Runner3dBridgeHandle bridgeHandle;
  final ValueChanged<Runner3dHudSnapshot> onHudUpdate;
  final ValueChanged<String> onEvent;
  final ValueChanged<Runner3dHudSnapshot> onFinished;

  @override
  State<Runner3dWebView> createState() => _Runner3dWebViewState();
}

class _Runner3dWebViewState extends State<Runner3dWebView>
    with WidgetsBindingObserver {
  final Runner3dAssetServer _server = Runner3dAssetServer();
  WebViewController? _controller;
  bool _sceneReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_boot());
  }

  Future<void> _boot() async {
    final uri = await _server.start();
    if (!mounted) return;

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0C1F27))
      ..addJavaScriptChannel(
        'CuhelaBridge',
        onMessageReceived: (JavaScriptMessage msg) {
          final parsed = Runner3dBridgeParser.tryParse(msg.message);
          if (parsed == null || !mounted) return;
          switch (parsed.kind) {
            case Runner3dBridgeKind.ready:
              widget.bridgeHandle._markReady();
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
          }
        },
      )
      ..loadRequest(uri);

    widget.bridgeHandle._attach(controller);
    if (!mounted) return;
    setState(() => _controller = controller);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      widget.bridgeHandle.setPaused(true);
    } else if (state == AppLifecycleState.resumed) {
      widget.bridgeHandle.setPaused(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.bridgeHandle._detach();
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
