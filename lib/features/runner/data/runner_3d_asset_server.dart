import 'dart:io';

import 'package:flutter/services.dart';

/// Serves bundled 3D WebGL runner assets over loopback (`127.0.0.1`) so
/// `GLTFLoader` and ES modules load cleanly offline with zero CORS barriers.
class Runner3dAssetServer {
  Runner3dAssetServer({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String _assetRoot = 'assets/runner_3d/';

  static const Map<String, String> _mimeTypes = {
    'html': 'text/html; charset=utf-8',
    'js': 'application/javascript; charset=utf-8',
    'css': 'text/css; charset=utf-8',
    'glb': 'model/gltf-binary',
    'png': 'image/png',
    'webp': 'image/webp',
    'json': 'application/json; charset=utf-8',
    'md': 'text/markdown; charset=utf-8',
  };

  final AssetBundle _bundle;
  HttpServer? _server;

  Uri? get entryUri {
    final s = _server;
    if (s == null) return null;
    return Uri.parse('http://127.0.0.1:${s.port}/index.html');
  }

  bool get isRunning => _server != null;

  Future<Uri> start() async {
    final existing = entryUri;
    if (existing != null) return existing;

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_handleRequest);
    return entryUri!;
  }

  Future<Uri> restart() async {
    try {
      await dispose();
    } catch (_) {}
    return start();
  }

  Future<void> _handleRequest(HttpRequest request) async {
    try {
      final rawPath = Uri.decodeComponent(request.uri.path);
      final trimmed = rawPath.startsWith('/') ? rawPath.substring(1) : rawPath;
      final relPath = trimmed.isEmpty ? 'index.html' : trimmed;

      if (relPath.contains('..') || relPath.contains('\\')) {
        request.response.statusCode = HttpStatus.forbidden;
        await request.response.close();
        return;
      }

      final byteData = await _bundle.load('$_assetRoot$relPath');
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      final dotIdx = relPath.lastIndexOf('.');
      final ext = dotIdx >= 0 ? relPath.substring(dotIdx + 1).toLowerCase() : '';
      final mime = _mimeTypes[ext] ?? 'application/octet-stream';

      request.response.statusCode = HttpStatus.ok;
      request.response.headers.set(HttpHeaders.contentTypeHeader, mime);
      request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      request.response.contentLength = bytes.length;
      request.response.add(bytes);
      await request.response.close();
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    final server = _server;
    _server = null;
    if (server != null) {
      await server.close(force: true);
    }
  }
}
