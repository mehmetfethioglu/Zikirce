import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/cloud_config.dart';
import '../models/cloud_models.dart';

abstract interface class ContentSyncService {
  int get cachedCorpusVersion;
  Future<File?> cachedCorpusFile();
  Future<CorpusUpdateResult> checkForUpdate({bool force = false});
}

class NoopContentSyncService implements ContentSyncService {
  const NoopContentSyncService({this.version = CloudConfig.bundledCorpusVersion});

  final int version;

  @override
  int get cachedCorpusVersion => version;

  @override
  Future<File?> cachedCorpusFile() async => null;

  @override
  Future<CorpusUpdateResult> checkForUpdate({bool force = false}) async {
    return CorpusUpdateResult(
      status: CorpusUpdateStatus.upToDate,
      activeVersion: version,
      message: 'Çevrimdışı mod',
    );
  }
}

class CloudContentSyncService implements ContentSyncService {
  CloudContentSyncService({
    required SharedPreferences sharedPreferences,
    required http.Client httpClient,
    CloudConfig cloudConfig = CloudConfig.production,
    Future<Directory> Function()? supportDirResolver,
  })  : _prefs = sharedPreferences,
        _client = httpClient,
        _config = cloudConfig,
        _supportDirResolver = supportDirResolver ?? getApplicationSupportDirectory;

  static const _versionKey = 'lugat_corpus_version_v1';
  static const _etagKey = 'lugat_corpus_etag_v1';
  static const _checkedAtKey = 'lugat_corpus_checked_at_v1';
  static const _cacheFileName = 'lugat_corpus_cache.json.gz';

  final SharedPreferences _prefs;
  final http.Client _client;
  final CloudConfig _config;
  final Future<Directory> Function() _supportDirResolver;

  @override
  int get cachedCorpusVersion {
    final stored = _prefs.getInt(_versionKey) ?? _config.bundledVersion;
    return stored < _config.bundledVersion
        ? _config.bundledVersion
        : stored;
  }

  @override
  Future<File?> cachedCorpusFile() async {
    try {
      final storedVersion = _prefs.getInt(_versionKey) ?? 0;
      if (storedVersion <= _config.bundledVersion) return null;
      final dir = await _supportDirResolver();
      final file = File('${dir.path}${Platform.pathSeparator}$_cacheFileName');
      if (await file.exists()) return file;
      return null;
    } on Exception catch (error) {
      debugPrint('Failed to resolve cached corpus file: $error');
      return null;
    }
  }

  @override
  Future<CorpusUpdateResult> checkForUpdate({bool force = false}) async {
    final currentVersion = cachedCorpusVersion;
    if (!_config.isEnabled) {
      return CorpusUpdateResult(
        status: CorpusUpdateStatus.offlineOrError,
        activeVersion: currentVersion,
        message: 'Bulut adresi yapılandırılmadı',
      );
    }

    if (!force && _isWithinCooldown()) {
      return CorpusUpdateResult(
        status: CorpusUpdateStatus.skippedCooldown,
        activeVersion: currentVersion,
      );
    }

    try {
      final manifest = await _fetchManifest();
      await _prefs.setInt(
        _checkedAtKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      if (manifest == null) {
        return CorpusUpdateResult(
          status: CorpusUpdateStatus.offlineOrError,
          activeVersion: currentVersion,
          message: 'Külliyat sunucusuna ulaşılamadı',
        );
      }

      if (manifest.version <= currentVersion) {
        return CorpusUpdateResult(
          status: CorpusUpdateStatus.upToDate,
          activeVersion: currentVersion,
          message: 'Külliyat güncel (v$currentVersion)',
        );
      }

      final downloaded = await _downloadAndVerify(manifest);
      if (!downloaded) {
        return CorpusUpdateResult(
          status: CorpusUpdateStatus.offlineOrError,
          activeVersion: currentVersion,
          message: 'Güncelleme doğrulaması başarısız',
        );
      }

      return CorpusUpdateResult(
        status: CorpusUpdateStatus.updated,
        activeVersion: manifest.version,
        message: 'v${manifest.version} (${manifest.quoteCount} vecize) indirildi',
      );
    } on Exception catch (error) {
      debugPrint('Content sync error: $error');
      return CorpusUpdateResult(
        status: CorpusUpdateStatus.offlineOrError,
        activeVersion: currentVersion,
        message: 'Çevrimdışı veya bağlantı zaman aşımı',
      );
    }
  }

  bool _isWithinCooldown() {
    final lastCheckedMs = _prefs.getInt(_checkedAtKey);
    if (lastCheckedMs == null) return false;
    final elapsed = DateTime.now().millisecondsSinceEpoch - lastCheckedMs;
    return elapsed >= 0 && elapsed < _config.manifestCheckCooldown.inMilliseconds;
  }

  Future<CorpusManifest?> _fetchManifest() async {
    final uri = Uri.parse('${_config.apiBaseUrl}/v1/content/manifest');
    final resp = await _client.get(uri).timeout(_config.requestTimeout);
    if (resp.statusCode != 200) return null;
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final manifest = CorpusManifest.fromJson(decoded);
    if (manifest.version <= 0 || manifest.file.isEmpty || manifest.sha256.isEmpty) {
      return null;
    }
    final etag = resp.headers['etag'];
    if (etag != null && etag.isNotEmpty) {
      await _prefs.setString(_etagKey, etag);
    }
    return manifest;
  }

  Future<bool> _downloadAndVerify(CorpusManifest manifest) async {
    final uri = Uri.parse('${_config.apiBaseUrl}/v1/content/corpus/${manifest.file}');
    final resp = await _client.get(uri).timeout(const Duration(seconds: 20));
    if (resp.statusCode != 200) return false;

    final bytes = resp.bodyBytes;
    final digestHex = sha256.convert(bytes).toString().toLowerCase();
    if (digestHex != manifest.sha256.toLowerCase()) {
      debugPrint('Corpus SHA-256 mismatch: expected ${manifest.sha256}, got $digestHex');
      return false;
    }

    // Verify gzip + JSON payload structure before swapping local cache
    final rawJson = utf8.decode(gzip.decode(bytes));
    final parsed = jsonDecode(rawJson);
    if (parsed is! Map<String, dynamic> ||
        parsed['packs'] is! List ||
        parsed['quotes'] is! List) {
      debugPrint('Downloaded corpus payload schema invalid');
      return false;
    }

    final dir = await _supportDirResolver();
    await dir.create(recursive: true);
    final sep = Platform.pathSeparator;
    final tmpFile = File('${dir.path}$sep$_cacheFileName.tmp');
    final targetFile = File('${dir.path}$sep$_cacheFileName');
    await tmpFile.writeAsBytes(bytes, flush: true);
    if (await targetFile.exists()) {
      await targetFile.delete();
    }
    await tmpFile.rename(targetFile.path);
    await _prefs.setInt(_versionKey, manifest.version);
    return true;
  }
}
