import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Imperative, lifecycle-safe bridge handle for sending serialized commands
/// into the Three.js WebView without dispatching asynchronous evaluateJavaScript
/// calls while backgrounded or disposed (preventing iOS WKWebView Pigeon aborts).
class Runner3dBridgeHandle {
  Future<void> Function(String script)? _jsExecutor;
  bool _ready = false;
  bool _backgrounded = false;
  bool _disposed = false;
  int _epoch = 0;
  Future<void> _jsQueue = Future<void>.value();

  (int, int)? _pendingIdle;
  (int, int)? _pendingStart;
  String? _pendingLibraryEnterJson;
  bool? _pendingPaused;

  bool get _canDispatch =>
      !_disposed && !_backgrounded && _ready && _jsExecutor != null;

  @visibleForTesting
  Future<void> get pendingQueue => _jsQueue;

  void attachController(WebViewController controller) {
    attachExecutor(controller.runJavaScript);
  }

  @visibleForTesting
  void attachExecutor(Future<void> Function(String script) executor) {
    _epoch += 1;
    _disposed = false;
    _ready = false;
    _jsExecutor = executor;
  }

  void markReady() {
    if (_disposed) return;
    _ready = true;
    if (!_backgrounded) {
      _flushPending();
    }
  }

  void markUnready() {
    _epoch += 1;
    _ready = false;
  }

  void setBackgrounded(bool backgrounded) {
    _backgrounded = backgrounded;
    if (backgrounded) {
      // Invalidate any queued follow-up scripts so they never hit WKWebView
      // while the scene/WebView is suspending.
      _epoch += 1;
      return;
    }
    if (_canDispatch) {
      _flushPending();
    }
  }

  void detach() {
    _epoch += 1;
    _disposed = true;
    _ready = false;
    _jsExecutor = null;
  }

  void _flushPending() {
    final paused = _pendingPaused;
    if (paused != null) {
      _pendingPaused = null;
      setPaused(paused);
    }
    final libJson = _pendingLibraryEnterJson;
    if (libJson != null) {
      _pendingLibraryEnterJson = null;
      enterMedreseLibrary(libJson);
      return;
    }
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

  Future<void> _safeRunJs(String script) {
    if (!_canDispatch) return Future<void>.value();
    final expectedEpoch = _epoch;
    _jsQueue = _jsQueue.then((_) async {
      final exec = _jsExecutor;
      if (expectedEpoch != _epoch || !_canDispatch || exec == null) return;
      try {
        await exec(script);
      } catch (_) {
        // Ignore WebView termination/navigation races safely.
      }
    });
    return _jsQueue;
  }

  void startRun(int runSeconds, int startingTotalMeters) {
    if (!_canDispatch) {
      _pendingStart = (runSeconds, startingTotalMeters);
      _pendingIdle = null;
      return;
    }
    _pendingStart = null;
    _pendingIdle = null;
    unawaited(
      _safeRunJs(
        'window.CuhelaRunner?.startRun($runSeconds, $startingTotalMeters);',
      ),
    );
  }

  void resetToIdle(int runSeconds, int startingTotalMeters) {
    if (!_canDispatch) {
      _pendingIdle = (runSeconds, startingTotalMeters);
      return;
    }
    _pendingIdle = null;
    unawaited(
      _safeRunJs(
        'window.CuhelaRunner?.resetToIdle($runSeconds, $startingTotalMeters);',
      ),
    );
  }

  void setPaused(bool paused) {
    if (!_canDispatch) {
      _pendingPaused = paused;
      return;
    }
    _pendingPaused = null;
    unawaited(_safeRunJs('window.CuhelaRunner?.setPaused($paused);'));
  }

  void enterMedreseLibrary(String payloadJson) {
    if (!_canDispatch) {
      _pendingLibraryEnterJson = payloadJson;
      return;
    }
    _pendingLibraryEnterJson = null;
    unawaited(
      _safeRunJs(
        'window.CuhelaRunner?.enterMedreseLibrary(${jsonEncode(payloadJson)});',
      ),
    );
  }

  void updateMedreseLibrary(String payloadJson) {
    if (!_canDispatch) return;
    unawaited(
      _safeRunJs(
        'window.CuhelaRunner?.updateMedreseLibrary(${jsonEncode(payloadJson)});',
      ),
    );
  }

  void focusMedreseShelf(String packId) {
    if (!_canDispatch) return;
    unawaited(
      _safeRunJs(
        'window.CuhelaRunner?.focusMedreseShelf(${jsonEncode(packId)});',
      ),
    );
  }

  void exitMedreseLibrary() {
    _pendingLibraryEnterJson = null;
    if (!_canDispatch) return;
    unawaited(_safeRunJs('window.CuhelaRunner?.exitMedreseLibrary();'));
  }
}
