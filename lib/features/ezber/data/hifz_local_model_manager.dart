import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/hifz_local_model_catalog.dart';

/// Immutable UI/service snapshot of installed offline Hifz AI packs and download status.
class HifzLocalModelManagerState {
  final Set<HifzLocalModelPackId> installedPackIds;
  final HifzEnginePreference preference;
  final bool qmlAdvisoryAccepted;
  final HifzLocalModelPackId? activeDownloadPackId;
  final double downloadProgress;
  final String? downloadStatusText;
  final String? errorMessage;
  final bool isInitialized;

  const HifzLocalModelManagerState({
    this.installedPackIds = const <HifzLocalModelPackId>{},
    this.preference = HifzEnginePreference.auto,
    this.qmlAdvisoryAccepted = false,
    this.activeDownloadPackId,
    this.downloadProgress = 0.0,
    this.downloadStatusText,
    this.errorMessage,
    this.isInitialized = false,
  });

  bool get isDownloading => activeDownloadPackId != null;

  HifzLocalModelPackId? get effectivePackId {
    if (preference == HifzEnginePreference.platformNative) return null;
    final mapped = preference.mappedPackId;
    if (mapped != null) {
      return installedPackIds.contains(mapped) ? mapped : null;
    }
    const autoPriority = <HifzLocalModelPackId>[
      HifzLocalModelPackId.muaalemInt8,
      HifzLocalModelPackId.muaalemInt4,
      HifzLocalModelPackId.whisperBase,
      HifzLocalModelPackId.whisperTiny,
    ];
    for (final candidate in autoPriority) {
      if (installedPackIds.contains(candidate)) return candidate;
    }
    return null;
  }

  String get activeEngineLabel {
    final packId = effectivePackId;
    if (packId == null) return 'Cihaz Yerleşik STT';
    return HifzLocalModelCatalog.byId(packId).shortLabel;
  }

  HifzLocalModelManagerState copyWith({
    Set<HifzLocalModelPackId>? installedPackIds,
    HifzEnginePreference? preference,
    bool? qmlAdvisoryAccepted,
    HifzLocalModelPackId? activeDownloadPackId,
    bool clearActiveDownload = false,
    double? downloadProgress,
    String? downloadStatusText,
    bool clearDownloadStatus = false,
    String? errorMessage,
    bool clearError = false,
    bool? isInitialized,
  }) {
    return HifzLocalModelManagerState(
      installedPackIds: installedPackIds ?? this.installedPackIds,
      preference: preference ?? this.preference,
      qmlAdvisoryAccepted: qmlAdvisoryAccepted ?? this.qmlAdvisoryAccepted,
      activeDownloadPackId: clearActiveDownload
          ? null
          : (activeDownloadPackId ?? this.activeDownloadPackId),
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadStatusText: clearDownloadStatus
          ? null
          : (downloadStatusText ?? this.downloadStatusText),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

/// Manages on-demand download, atomic SHA-256 verification, deletion, and preference
/// persistence for offline Hifz AI models.
class HifzLocalModelManager {
  static const String prefEngineKey = 'hifz_ai_engine_pref_v1';
  static const String prefQmlAdvisoryKey = 'hifz_qml_advisory_accepted_v1';
  static const String _rootFolderName = 'hifz_local_models';

  final Dio _dio;
  final Future<Directory> Function() _baseDirProvider;
  CancelToken? _activeCancelToken;

  HifzLocalModelManager({
    Dio? dio,
    Future<Directory> Function()? baseDirProvider,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(minutes: 10),
                followRedirects: true,
              ),
            ),
        _baseDirProvider = baseDirProvider ?? getApplicationSupportDirectory;

  Future<Directory> packDirectory(HifzLocalModelPackId id) async {
    final base = await _baseDirProvider();
    return Directory(p.join(base.path, _rootFolderName, id.name));
  }

  Future<String> filePath(HifzLocalModelPackId id, String fileName) async {
    final dir = await packDirectory(id);
    return p.join(dir.path, fileName);
  }

  Future<bool> isPackInstalled(HifzLocalModelPackId id) async {
    try {
      final pack = HifzLocalModelCatalog.byId(id);
      final dir = await packDirectory(id);
      if (!dir.existsSync()) return false;
      for (final spec in pack.files) {
        final file = File(p.join(dir.path, spec.fileName));
        if (!file.existsSync()) return false;
        if (file.lengthSync() != spec.expectedBytes) return false;
      }
      return true;
    } catch (e) {
      debugPrint('[HifzLocalModelManager] isPackInstalled($id) error: $e');
      return false;
    }
  }

  Future<Set<HifzLocalModelPackId>> getInstalledPackIds() async {
    final installed = <HifzLocalModelPackId>{};
    for (final pack in HifzLocalModelCatalog.packs) {
      if (await isPackInstalled(pack.id)) {
        installed.add(pack.id);
      }
    }
    return installed;
  }

  Future<HifzEnginePreference> loadPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefEngineKey);
      for (final pref in HifzEnginePreference.values) {
        if (pref.name == raw) return pref;
      }
    } catch (e) {
      debugPrint('[HifzLocalModelManager] loadPreference error: $e');
    }
    return HifzEnginePreference.auto;
  }

  Future<void> setPreference(HifzEnginePreference preference) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefEngineKey, preference.name);
  }

  Future<bool> isQmlAdvisoryAccepted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(prefQmlAdvisoryKey) ?? false;
    } catch (e) {
      debugPrint('[HifzLocalModelManager] isQmlAdvisoryAccepted error: $e');
      return false;
    }
  }

  Future<void> acceptQmlAdvisory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefQmlAdvisoryKey, true);
  }

  /// Resolves the active local model pack using user preference and installed state.
  Future<HifzLocalModelPackId?> resolveEffectivePackId() async {
    final preference = await loadPreference();
    if (preference == HifzEnginePreference.platformNative) return null;
    final installed = await getInstalledPackIds();
    return HifzLocalModelManagerState(
      installedPackIds: installed,
      preference: preference,
    ).effectivePackId;
  }

  /// Downloads all files for [packId] sequentially into `.part` temp files,
  /// verifies byte size & SHA-256 (when provided), then atomically renames.
  Future<void> downloadPack(
    HifzLocalModelPackId packId, {
    void Function(double progress, String status)? onProgress,
  }) async {
    final pack = HifzLocalModelCatalog.byId(packId);
    final dir = await packDirectory(packId);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }

    _activeCancelToken?.cancel('replaced_by_new_download');
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    final totalBytes = pack.totalBytes;
    var completedBytes = 0;

    try {
      for (var i = 0; i < pack.files.length; i++) {
        final spec = pack.files[i];
        final targetPath = p.join(dir.path, spec.fileName);
        final targetFile = File(targetPath);
        if (targetFile.existsSync() && targetFile.lengthSync() == spec.expectedBytes) {
          completedBytes += spec.expectedBytes;
          final pct = totalBytes == 0 ? 1.0 : (completedBytes / totalBytes).clamp(0.0, 1.0);
          onProgress?.call(pct, '${spec.fileName} hazır.');
          continue;
        }

        final partPath = '$targetPath.part';
        final partFile = File(partPath);
        if (partFile.existsSync()) {
          await partFile.delete();
        }

        onProgress?.call(
          totalBytes == 0 ? 0.0 : (completedBytes / totalBytes).clamp(0.0, 1.0),
          'İndiriliyor (${i + 1}/${pack.files.length}): ${spec.fileName}',
        );

        await _dio.download(
          spec.downloadUrl,
          partPath,
          cancelToken: cancelToken,
          onReceiveProgress: (received, total) {
            final safeTotal = total > 0 ? total : spec.expectedBytes;
            final current = completedBytes + received.clamp(0, safeTotal);
            final pct = totalBytes == 0 ? 0.0 : (current / totalBytes).clamp(0.0, 0.99);
            onProgress?.call(
              pct,
              'İndiriliyor (${i + 1}/${pack.files.length}): ${(pct * 100).round()}%',
            );
          },
        );

        onProgress?.call(
          totalBytes == 0 ? 0.99 : ((completedBytes + spec.expectedBytes) / totalBytes).clamp(0.0, 0.99),
          'Doğrulanıyor: ${spec.fileName}',
        );

        final actualBytes = await partFile.length();
        if (actualBytes != spec.expectedBytes) {
          await _safeDelete(partFile);
          throw FormatException(
            'Boyut uyuşmazlığı (${spec.fileName}): beklenen ${spec.expectedBytes}, gelen $actualBytes',
          );
        }

        final expectedSha = spec.sha256;
        if (expectedSha != null && expectedSha.isNotEmpty) {
          final digest = await sha256.bind(partFile.openRead()).first;
          if (digest.toString().toLowerCase() != expectedSha.toLowerCase()) {
            await _safeDelete(partFile);
            throw FormatException('SHA-256 doğrulama hatası (${spec.fileName}).');
          }
        }

        if (targetFile.existsSync()) {
          await targetFile.delete();
        }
        await partFile.rename(targetPath);
        completedBytes += spec.expectedBytes;
      }
      onProgress?.call(1.0, '${pack.shortLabel} hazır.');
    } catch (e) {
      await _cleanupPartFiles(dir);
      rethrow;
    } finally {
      if (identical(_activeCancelToken, cancelToken)) {
        _activeCancelToken = null;
      }
    }
  }

  void cancelDownload() {
    _activeCancelToken?.cancel('user_cancelled');
    _activeCancelToken = null;
  }

  Future<void> deletePack(HifzLocalModelPackId packId) async {
    try {
      final dir = await packDirectory(packId);
      if (dir.existsSync()) {
        await dir.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('[HifzLocalModelManager] deletePack($packId) error: $e');
      rethrow;
    }
  }

  Future<void> _cleanupPartFiles(Directory dir) async {
    if (!dir.existsSync()) return;
    try {
      for (final entity in dir.listSync()) {
        if (entity is File && entity.path.endsWith('.part')) {
          await _safeDelete(entity);
        }
      }
    } catch (e) {
      debugPrint('[HifzLocalModelManager] _cleanupPartFiles error: $e');
    }
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } catch (e) {
      debugPrint('[HifzLocalModelManager] _safeDelete error: $e');
    }
  }
}
