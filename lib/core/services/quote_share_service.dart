import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

abstract interface class QuoteShareService {
  Future<bool> shareQuoteImage({
    required Uint8List pngBytes,
    required String fileName,
    required String shareText,
  });
}

class NativeQuoteShareService implements QuoteShareService {
  @override
  Future<bool> shareQuoteImage({
    required Uint8List pngBytes,
    required String fileName,
    required String shareText,
  }) async {
    try {
      final tempDir = await getTemporaryDirectory();
      // Best-effort cleanup of older generated quote card images
      try {
        await for (final entity in tempDir.list()) {
          if (entity is File &&
              (entity.path.contains('cuhela_kart_') ||
                  entity.path.contains('lugat_kart_')) &&
              entity.path.endsWith('.png')) {
            await entity.delete();
          }
        }
      } on Exception catch (error) {
        debugPrint('Skipping old temp card cleanup: $error');
      }

      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pngBytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: shareText,
        ),
      );
      return true;
    } on Exception catch (error) {
      debugPrint('Failed to share quote card: $error');
      return false;
    }
  }
}
