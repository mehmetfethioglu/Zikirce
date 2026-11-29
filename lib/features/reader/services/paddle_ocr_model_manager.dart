import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/paddle_ocr_models.dart';

/// Specification for a single pinned PaddleOCR ONNX model or YAML dictionary asset.
@immutable
class PaddleOcrAssetSpec {
  final String id;
  final String fileName;
  final String downloadUrl;
  final int expectedBytes;
  final String expectedSha256;

  const PaddleOcrAssetSpec({
    required this.id,
    required this.fileName,
    required this.downloadUrl,
    required this.expectedBytes,
    required this.expectedSha256,
  });
}

/// Download lifecycle for the offline `PP-DocLayout-S` + `PP-OCRv5` ONNX pack.
enum PaddleOcrDownloadStatus {
  notDownloaded,
  downloading,
  ready,
  failed,
}

/// Observable download progress snapshot for Settings / diagnostics UI.
@immutable
class PaddleOcrModelState {
  final PaddleOcrDownloadStatus status;
  final int downloadedBytes;
  final int totalBytes;
  final String? activeAssetId;
  final String? errorMessage;

  const PaddleOcrModelState({
    this.status = PaddleOcrDownloadStatus.notDownloaded,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.activeAssetId,
    this.errorMessage,
  });

  double get progress =>
      totalBytes <= 0 ? 0.0 : (downloadedBytes / totalBytes).clamp(0.0, 1.0);

  PaddleOcrModelState copyWith({
    PaddleOcrDownloadStatus? status,
    int? downloadedBytes,
    int? totalBytes,
    String? activeAssetId,
    bool clearActiveAsset = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return PaddleOcrModelState(
      status: status ?? this.status,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      activeAssetId:
          clearActiveAsset ? null : (activeAssetId ?? this.activeAssetId),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

typedef PaddleAssetStreamDownloader = Future<void> Function(
  Uri url,
  File targetPartFile,
  void Function(int bytesChunk) onChunk,
);

class _DigestAccumulatorSink implements Sink<Digest> {
  Digest? digest;

  @override
  void add(Digest data) {
    digest = data;
  }

  @override
  void close() {}
}

/// Manages the SHA-256 verified ~24.6 MiB offline `PP-DocLayout-S` + `PP-OCRv5 Mobile`
/// ONNX bundle (`Apache 2.0`), stored outside the APK under `<appSupport>/paddle_onnx_v5/`.
class PaddleOcrModelManager {
  static const List<PaddleOcrAssetSpec> defaultSpecs = [
    PaddleOcrAssetSpec(
      id: 'layout',
      fileName: 'pp_doclayout_s.onnx',
      downloadUrl:
          'https://huggingface.co/stefanj0/PP-DocLayout-S-ONNX/resolve/7e851b9e5ad66613d7318a3213ab3336ebe0a514/pp_doclayout_s.onnx',
      expectedBytes: 4917852,
      expectedSha256:
          '33688dbee1c23e34b81777e97cb428eb40f24b242c02b5f623484959e830aec8',
    ),
    PaddleOcrAssetSpec(
      id: 'det',
      fileName: 'pp_ocrv5_mobile_det.onnx',
      downloadUrl:
          'https://huggingface.co/PaddlePaddle/PP-OCRv5_mobile_det_onnx/resolve/e6f4fa85f00e168c862bc462aebca69eef9b3d3d/inference.onnx',
      expectedBytes: 4826518,
      expectedSha256:
          'a431985659dc921974177a95adcfbb90fd9e51989a5e04d70d0b75f597b6e61d',
    ),
    PaddleOcrAssetSpec(
      id: 'latin_rec',
      fileName: 'latin_pp_ocrv5_mobile_rec.onnx',
      downloadUrl:
          'https://huggingface.co/PaddlePaddle/latin_PP-OCRv5_mobile_rec_onnx/resolve/89d3a50e2c27e2e7cceeab0e944c25c807d5db4f/inference.onnx',
      expectedBytes: 8042023,
      expectedSha256:
          '7888113072263cb471b93f66dd5e2ad70548dc526fa1ace760d0d973dd121498',
    ),
    PaddleOcrAssetSpec(
      id: 'latin_dict',
      fileName: 'latin_pp_ocrv5_mobile_rec.yml',
      downloadUrl:
          'https://huggingface.co/PaddlePaddle/latin_PP-OCRv5_mobile_rec_onnx/resolve/89d3a50e2c27e2e7cceeab0e944c25c807d5db4f/inference.yml',
      expectedBytes: 6817,
      expectedSha256:
          '0bbe984570f597af3638e50bdf2e8276f3ab26a61966096538b3b0d1849f5c84',
    ),
    PaddleOcrAssetSpec(
      id: 'arabic_rec',
      fileName: 'arabic_pp_ocrv5_mobile_rec.onnx',
      downloadUrl:
          'https://huggingface.co/PaddlePaddle/arabic_PP-OCRv5_mobile_rec_onnx/resolve/14aaedcd75825982689ecf5cd64ab33ee083215a/inference.onnx',
      expectedBytes: 7998947,
      expectedSha256:
          '799113ebf267fbe742deb99eb36e8d42c9ddc5291ceacf92add41b4d52a59110',
    ),
    PaddleOcrAssetSpec(
      id: 'arabic_dict',
      fileName: 'arabic_pp_ocrv5_mobile_rec.yml',
      downloadUrl:
          'https://huggingface.co/PaddlePaddle/arabic_PP-OCRv5_mobile_rec_onnx/resolve/14aaedcd75825982689ecf5cd64ab33ee083215a/inference.yml',
      expectedBytes: 6165,
      expectedSha256:
          '21368419e6c016c31db55d316d59e11c128e1913e6e6fe10287084710043d3a6',
    ),
  ];

  static final PaddleOcrModelManager instance = PaddleOcrModelManager();

  final List<PaddleOcrAssetSpec> specs;
  final Future<Directory> Function() _rootDirectoryProvider;
  final PaddleAssetStreamDownloader _downloader;

  final ValueNotifier<PaddleOcrModelState> stateNotifier =
      ValueNotifier<PaddleOcrModelState>(const PaddleOcrModelState());

  final Map<String, ({int length, int modifiedMs})> _verifiedCache = {};
  Future<bool>? _inFlightDownload;
  bool _disposed = false;

  PaddleOcrModelManager({
    this.specs = defaultSpecs,
    Future<Directory> Function()? rootDirectoryProvider,
    PaddleAssetStreamDownloader? downloader,
  })  : _rootDirectoryProvider =
            rootDirectoryProvider ?? getApplicationSupportDirectory,
        _downloader = downloader ?? _defaultStreamDownload;

  int get totalRequiredBytes =>
      specs.fold<int>(0, (sum, spec) => sum + spec.expectedBytes);

  Future<Directory> resolveModelsDirectory() async {
    final root = await _rootDirectoryProvider();
    return Directory(p.join(root.path, 'paddle_onnx_v5'));
  }

  /// Checks whether all 6 ONNX models and YAML dictionaries exist and pass strict SHA-256 verification.
  Future<bool> areAllModelsReady() async {
    try {
      final dir = await resolveModelsDirectory();
      if (!await dir.exists()) return false;
      for (final spec in specs) {
        final file = File(p.join(dir.path, spec.fileName));
        if (!await _verifyExistingFile(file, spec)) {
          return false;
        }
      }
      _emitState(
        PaddleOcrModelState(
          status: PaddleOcrDownloadStatus.ready,
          downloadedBytes: totalRequiredBytes,
          totalBytes: totalRequiredBytes,
        ),
      );
      return true;
    } catch (e) {
      debugPrint('PaddleOcrModelManager.areAllModelsReady warning: $e');
      return false;
    }
  }

  /// Returns verified local paths if ready, or `null` when offline/not downloaded yet.
  Future<PaddleModelPaths?> getModelPathsIfReady() async {
    if (!await areAllModelsReady()) return null;
    final dir = await resolveModelsDirectory();
    final byId = <String, String>{};
    for (final spec in specs) {
      byId[spec.id] = p.join(dir.path, spec.fileName);
    }
    if (!byId.containsKey('layout') ||
        !byId.containsKey('det') ||
        !byId.containsKey('latin_rec') ||
        !byId.containsKey('latin_dict') ||
        !byId.containsKey('arabic_rec') ||
        !byId.containsKey('arabic_dict')) {
      return null;
    }
    return PaddleModelPaths(
      layoutModelPath: byId['layout']!,
      detModelPath: byId['det']!,
      latinRecModelPath: byId['latin_rec']!,
      latinDictPath: byId['latin_dict']!,
      arabicRecModelPath: byId['arabic_rec']!,
      arabicDictPath: byId['arabic_dict']!,
    );
  }

  /// Non-blocking background download trigger used on mobile reader startup.
  Future<void> ensureModelsDownloadedInBackground() async {
    try {
      await ensureModelsDownloaded();
    } catch (e) {
      debugPrint('PaddleOcrModelManager background download notice: $e');
    }
  }

  /// Downloads missing or corrupted assets into `.part` files, verifies SHA-256, and atomically promotes them.
  Future<bool> ensureModelsDownloaded() {
    if (_inFlightDownload != null) {
      return _inFlightDownload!;
    }
    final future = _downloadMissingModelsInternal();
    _inFlightDownload = future.whenComplete(() {
      _inFlightDownload = null;
    });
    return _inFlightDownload!;
  }

  /// Deletes cached ONNX models from disk and resets state.
  Future<void> clearDownloadedModels() async {
    try {
      final dir = await resolveModelsDirectory();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      _verifiedCache.clear();
      _emitState(const PaddleOcrModelState());
    } catch (e) {
      debugPrint('PaddleOcrModelManager clearDownloadedModels error: $e');
    }
  }

  Future<bool> _downloadMissingModelsInternal() async {
    try {
      final dir = await resolveModelsDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final totalBytes = totalRequiredBytes;
      int completedPriorBytes = 0;

      final specsToDownload = <PaddleOcrAssetSpec>[];
      for (final spec in specs) {
        final target = File(p.join(dir.path, spec.fileName));
        if (await _verifyExistingFile(target, spec)) {
          completedPriorBytes += spec.expectedBytes;
        } else {
          specsToDownload.add(spec);
        }
      }

      if (specsToDownload.isEmpty) {
        _emitState(
          PaddleOcrModelState(
            status: PaddleOcrDownloadStatus.ready,
            downloadedBytes: totalBytes,
            totalBytes: totalBytes,
          ),
        );
        return true;
      }

      for (final spec in specsToDownload) {
        final targetFile = File(p.join(dir.path, spec.fileName));
        final partFile = File('${targetFile.path}.part');
        int currentBytes = 0;

        _emitState(
          PaddleOcrModelState(
            status: PaddleOcrDownloadStatus.downloading,
            downloadedBytes: completedPriorBytes,
            totalBytes: totalBytes,
            activeAssetId: spec.id,
          ),
        );

        try {
          if (await partFile.exists()) {
            await partFile.delete();
          }

          await _downloader(
            Uri.parse(spec.downloadUrl),
            partFile,
            (chunkLen) {
              currentBytes += chunkLen;
              _emitState(
                PaddleOcrModelState(
                  status: PaddleOcrDownloadStatus.downloading,
                  downloadedBytes: completedPriorBytes + currentBytes,
                  totalBytes: totalBytes,
                  activeAssetId: spec.id,
                ),
              );
            },
          );

          final isValidPart = await _verifyFileStrict(partFile, spec);
          if (!isValidPart) {
            if (await partFile.exists()) {
              await partFile.delete();
            }
            _emitState(
              PaddleOcrModelState(
                status: PaddleOcrDownloadStatus.failed,
                downloadedBytes: completedPriorBytes,
                totalBytes: totalBytes,
                activeAssetId: spec.id,
                errorMessage:
                    '${spec.fileName} SHA-256 doğrulaması başarısız oldu.',
              ),
            );
            return false;
          }

          if (await targetFile.exists()) {
            await targetFile.delete();
          }
          await partFile.rename(targetFile.path);
          final stat = await targetFile.stat();
          _verifiedCache[targetFile.path] = (
            length: stat.size,
            modifiedMs: stat.modified.millisecondsSinceEpoch,
          );
          completedPriorBytes += spec.expectedBytes;
        } catch (e) {
          debugPrint(
            'PaddleOcrModelManager download error (${spec.fileName}): $e',
          );
          try {
            if (await partFile.exists()) {
              await partFile.delete();
            }
          } catch (cleanupErr) {
            debugPrint(
              'PaddleOcrModelManager part cleanup warning: $cleanupErr',
            );
          }
          _emitState(
            PaddleOcrModelState(
              status: PaddleOcrDownloadStatus.failed,
              downloadedBytes: completedPriorBytes,
              totalBytes: totalBytes,
              activeAssetId: spec.id,
              errorMessage: e.toString(),
            ),
          );
          return false;
        }
      }

      _emitState(
        PaddleOcrModelState(
          status: PaddleOcrDownloadStatus.ready,
          downloadedBytes: totalBytes,
          totalBytes: totalBytes,
        ),
      );
      return true;
    } catch (e) {
      debugPrint('PaddleOcrModelManager fatal error: $e');
      _emitState(
        PaddleOcrModelState(
          status: PaddleOcrDownloadStatus.failed,
          downloadedBytes: 0,
          totalBytes: totalRequiredBytes,
          errorMessage: e.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> _verifyExistingFile(
    File file,
    PaddleOcrAssetSpec spec,
  ) async {
    if (!await file.exists()) {
      _verifiedCache.remove(file.path);
      return false;
    }
    final stat = await file.stat();
    if (stat.size != spec.expectedBytes) {
      _verifiedCache.remove(file.path);
      return false;
    }
    final cached = _verifiedCache[file.path];
    if (cached != null &&
        cached.length == stat.size &&
        cached.modifiedMs == stat.modified.millisecondsSinceEpoch) {
      return true;
    }
    final ok = await _verifyFileStrict(file, spec);
    if (ok) {
      _verifiedCache[file.path] = (
        length: stat.size,
        modifiedMs: stat.modified.millisecondsSinceEpoch,
      );
    } else {
      _verifiedCache.remove(file.path);
    }
    return ok;
  }

  Future<bool> _verifyFileStrict(
    File file,
    PaddleOcrAssetSpec spec,
  ) async {
    if (!await file.exists()) return false;
    final length = await file.length();
    if (length != spec.expectedBytes) return false;

    final sink = _DigestAccumulatorSink();
    final input = sha256.startChunkedConversion(sink);
    try {
      await for (final chunk in file.openRead()) {
        input.add(chunk);
      }
    } finally {
      input.close();
    }
    final actualHex = sink.digest?.toString().toLowerCase() ?? '';
    return actualHex == spec.expectedSha256.toLowerCase();
  }

  void _emitState(PaddleOcrModelState next) {
    if (_disposed) return;
    stateNotifier.value = next;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _verifiedCache.clear();
    stateNotifier.dispose();
  }

  static Future<void> _defaultStreamDownload(
    Uri url,
    File targetPartFile,
    void Function(int bytesChunk) onChunk,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20)
      ..userAgent = 'TahrirReader/1.0';
    IOSink? sink;
    try {
      final request = await client.getUrl(url);
      request.followRedirects = true;
      request.maxRedirects = 5;
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'HTTP ${response.statusCode} while fetching $url',
          uri: url,
        );
      }
      sink = targetPartFile.openWrite(mode: FileMode.writeOnly);
      await for (final chunk in response) {
        sink.add(chunk);
        onChunk(chunk.length);
      }
      await sink.flush();
    } finally {
      try {
        await sink?.close();
      } catch (e) {
        debugPrint('PaddleOcrModelManager sink close warning: $e');
      }
      client.close(force: true);
    }
  }
}
