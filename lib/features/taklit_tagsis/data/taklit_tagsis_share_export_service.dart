import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

class ShareSaveResult {
  const ShareSaveResult({
    required this.filePath,
    required this.locationLabel,
  });

  final String filePath;
  final String locationLabel;
}

abstract interface class TaklitTagsisShareExporter {
  Future<void> sharePng({
    required Uint8List bytes,
    required String brandName,
    required String caption,
  });

  Future<ShareSaveResult> savePng({
    required Uint8List bytes,
    required String brandName,
  });
}

class TaklitTagsisShareExportService implements TaklitTagsisShareExporter {
  const TaklitTagsisShareExportService({this.preferredDirectory});

  static const String _androidDownloadPath = '/storage/emulated/0/Download';
  static const String _downloadLabel = 'İndirilenler (Download)';
  static const String _tempLabel = 'Geçici Klasör';

  final Directory? preferredDirectory;

  @override
  Future<void> sharePng({
    required Uint8List bytes,
    required String brandName,
    required String caption,
  }) async {
    final sanitizedName = brandName.replaceAll(RegExp(r'\s+'), '_');
    final fileName =
        'bakanlik_ikaz_${sanitizedName}_${DateTime.now().millisecondsSinceEpoch}.png';
    final file = File('${Directory.systemTemp.path}/$fileName');
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: caption,
    );
  }

  @override
  Future<ShareSaveResult> savePng({
    required Uint8List bytes,
    required String brandName,
  }) async {
    final cleanName = brandName.replaceAll(RegExp(r'[^\w]'), '_');
    final fileName =
        'Bakanlik_Ikaz_${cleanName}_${DateTime.now().millisecondsSinceEpoch}.png';

    final targetDir = _resolveSaveDirectory();
    final file = File('${targetDir.path}/$fileName');
    await file.writeAsBytes(bytes);

    final locationLabel =
        targetDir.path == Directory.systemTemp.path ? _tempLabel : _downloadLabel;

    return ShareSaveResult(
      filePath: file.path,
      locationLabel: locationLabel,
    );
  }

  Directory _resolveSaveDirectory() {
    final preferred = preferredDirectory;
    if (preferred != null) {
      return preferred;
    }

    final androidDownload = Directory(_androidDownloadPath);
    if (androidDownload.existsSync()) {
      return androidDownload;
    }
    return Directory.systemTemp;
  }
}
