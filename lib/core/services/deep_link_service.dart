import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract interface class DeepLinkService {
  Future<String?> getInitialLink();
  Stream<String> get links;
  void dispose();
}

class NoopDeepLinkService implements DeepLinkService {
  const NoopDeepLinkService();

  @override
  Future<String?> getInitialLink() async => null;

  @override
  Stream<String> get links => const Stream<String>.empty();

  @override
  void dispose() {}
}

class MethodChannelDeepLinkService implements DeepLinkService {
  MethodChannelDeepLinkService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static const String _channelName = 'com.akarworks.cuhela/deep_link';

  final MethodChannel _channel;
  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  bool _disposed = false;

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (_disposed) return null;
    if (call.method == 'onDeepLink') {
      final raw = call.arguments;
      if (raw is String && raw.trim().isNotEmpty && !_controller.isClosed) {
        _controller.add(raw.trim());
      }
    }
    return null;
  }

  @override
  Future<String?> getInitialLink() async {
    if (_disposed || kIsWeb) return null;
    try {
      final raw = await _channel.invokeMethod<String>('getInitialLink');
      final trimmed = raw?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Stream<String> get links => _controller.stream;

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _channel.setMethodCallHandler(null);
    unawaited(_controller.close());
  }
}
