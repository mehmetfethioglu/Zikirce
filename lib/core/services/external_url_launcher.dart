import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Dış bağlantı açma sonucu.
enum ExternalUrlLaunchStatus {
  opened,
  copiedFallback,
  invalidUrl,
}

typedef ExternalUrlLaunchDelegate = Future<bool> Function(Uri uri);

/// YouTube video rehberleri ve dış bağlantılar için platform-uyumlu açıcı.
///
/// Masaüstü (Windows/macOS/Linux) ve Android kanalı üzerinden tarayıcıyı açar;
/// açılamayan ortamlarda adresi panoya kopyalayıp güvenli geri dönüş sağlar.
class ExternalUrlLauncher {
  const ExternalUrlLauncher._();

  static const MethodChannel _filesChannel =
      MethodChannel('com.akarworks.hasibu/files');

  @visibleForTesting
  static ExternalUrlLaunchDelegate? testDelegate;

  /// Yalnızca geçerli `http` veya `https` adreslerini kabul eder.
  static Uri? parseValidWebUri(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;
    final scheme = parsed.scheme.toLowerCase();
    if ((scheme != 'https' && scheme != 'http') || parsed.host.isEmpty) {
      return null;
    }
    return parsed;
  }

  /// Verilen web adresini sistem tarayıcısında açmayı dener; başarısız olursa panoya kopyalar.
  static Future<ExternalUrlLaunchStatus> openUrl(String rawUrl) async {
    final uri = parseValidWebUri(rawUrl);
    if (uri == null) return ExternalUrlLaunchStatus.invalidUrl;

    try {
      final delegate = testDelegate;
      if (delegate != null) {
        final ok = await delegate(uri);
        return ok
            ? ExternalUrlLaunchStatus.opened
            : await _copyFallback(uri);
      }

      if (!kIsWeb) {
        final opened = await _openOnPlatform(uri);
        if (opened) return ExternalUrlLaunchStatus.opened;
      }
    } catch (e) {
      debugPrint('ExternalUrlLauncher.openUrl hatası: $e');
    }

    return _copyFallback(uri);
  }

  static Future<bool> _openOnPlatform(Uri uri) async {
    final target = uri.toString();
    if (Platform.isWindows) {
      for (final edgePath in const <String>[
        r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
        r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
      ]) {
        if (File(edgePath).existsSync()) {
          await Process.start(edgePath, <String>[target]);
          return true;
        }
      }
      final res = await Process.run(
        'rundll32',
        <String>['url.dll,FileProtocolHandler', target],
      );
      return res.exitCode == 0;
    }
    if (Platform.isMacOS) {
      final res = await Process.run('open', <String>[target]);
      return res.exitCode == 0;
    }
    if (Platform.isLinux) {
      final res = await Process.run('xdg-open', <String>[target]);
      return res.exitCode == 0;
    }
    if (Platform.isAndroid) {
      final ok = await _filesChannel.invokeMethod<bool>(
        'openExternalUrl',
        <String, Object?>{'url': target},
      );
      return ok == true;
    }
    return false;
  }

  static Future<ExternalUrlLaunchStatus> _copyFallback(Uri uri) async {
    try {
      await Clipboard.setData(ClipboardData(text: uri.toString()));
    } catch (e) {
      debugPrint('ExternalUrlLauncher pano kopyalama hatası: $e');
    }
    return ExternalUrlLaunchStatus.copiedFallback;
  }
}
