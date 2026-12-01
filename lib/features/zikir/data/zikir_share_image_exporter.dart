import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

abstract final class ZikirShareImageExporter {
  static Future<String> writeTempPng(Uint8List pngBytes) async {
    final tempDir = await getTemporaryDirectory();
    final fileName =
        'zikirce_kart_${DateTime.now().millisecondsSinceEpoch}.png';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(pngBytes);
    return file.path;
  }
}
