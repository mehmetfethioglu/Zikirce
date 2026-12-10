import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/cloud_config.dart';
import 'turkish_letter_audio.dart';
import 'voice_cache_pruner.dart';

enum VoiceClipKind { word, meaning, initialLetter }

extension VoiceClipKindPath on VoiceClipKind {
  String get segment => switch (this) {
        VoiceClipKind.word => 'w',
        VoiceClipKind.meaning => 'm',
        VoiceClipKind.initialLetter => 'letters',
      };
}

const Map<String, String> _trAsciiMap = {
  'Ç': 'c',
  'Ğ': 'g',
  'İ': 'i',
  'Ö': 'o',
  'Ş': 's',
  'Ü': 'u',
  'ç': 'c',
  'ğ': 'g',
  'ı': 'i',
  'ö': 'o',
  'ş': 's',
  'ü': 'u',
  'Â': 'a',
  'Î': 'i',
  'Û': 'u',
  'â': 'a',
  'î': 'i',
  'û': 'u',
};

final RegExp _nonAlnumRe = RegExp(r'[^a-z0-9]+');
final RegExp _edgeUnderscoreRe = RegExp(r'^_+|_+$');

/// Computes the deterministic `<slug>_<sha1_8>` audio clip identifier.
String computeCuhelaAudioId(String wordKey) {
  final buf = StringBuffer();
  for (final rune in wordKey.runes) {
    final ch = String.fromCharCode(rune);
    buf.write(_trAsciiMap[ch] ?? ch.toLowerCase());
  }
  final slug = buf
      .toString()
      .replaceAll(_nonAlnumRe, '_')
      .replaceAll(_edgeUnderscoreRe, '');
  final safeSlug = slug.isEmpty ? 'word' : slug;
  final digest = sha1.convert(utf8.encode(wordKey)).toString().substring(0, 8);
  return '${safeSlug}_$digest';
}

abstract interface class VoiceNarrationService {
  Future<void> prefetchWords(Iterable<String> wordKeys);
  Future<void> playClip(
    String wordKey,
    VoiceClipKind kind, {
    bool waitComplete = false,
  });
  Future<void> playSequence(
    List<(String wordKey, VoiceClipKind kind)> clips, {
    Duration gap = const Duration(milliseconds: 350),
  });
  Future<void> stop();
  Future<void> clearCache();
  void dispose();
}

class NoopVoiceNarrationService implements VoiceNarrationService {
  const NoopVoiceNarrationService();

  @override
  Future<void> prefetchWords(Iterable<String> wordKeys) async {}

  @override
  Future<void> playClip(
    String wordKey,
    VoiceClipKind kind, {
    bool waitComplete = false,
  }) async {}

  @override
  Future<void> playSequence(
    List<(String wordKey, VoiceClipKind kind)> clips, {
    Duration gap = const Duration(milliseconds: 350),
  }) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> clearCache() async {}

  @override
  void dispose() {}
}

class CloudVoiceNarrationService implements VoiceNarrationService {
  CloudVoiceNarrationService({
    required http.Client httpClient,
    CloudConfig cloudConfig = CloudConfig.production,
    Future<Directory> Function()? cacheDirResolver,
    this.maxCacheBytes = 80 * 1024 * 1024,
    this.pruneEveryNWrites = 10,
    this._customPlayer,
  })  : _client = httpClient,
        _config = cloudConfig,
        _cacheDirResolver = cacheDirResolver ?? getApplicationSupportDirectory;

  final http.Client _client;
  final CloudConfig _config;
  final Future<Directory> Function() _cacheDirResolver;
  final int maxCacheBytes;
  final int pruneEveryNWrites;
  final Future<void> Function(Source source, {required bool waitComplete})?
      _customPlayer;

  final Map<String, Future<File?>> _inflight = {};
  final Set<String> _missingKeys = {};

  AudioPlayer? _player;
  Completer<void>? _activeWaiter;
  Future<void> _playerOp = Future<void>.value();
  int _playEpoch = 0;
  int _writesSincePrune = 0;
  bool _legacyCacheCleaned = false;
  bool _disposed = false;

  Future<T> _serializedPlayerOp<T>(Future<T> Function() action) {
    final next = _playerOp.then((_) => action(), onError: (_) => action());
    _playerOp = next.then((_) {}, onError: (_) {});
    return next;
  }

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final player = AudioPlayer();
    try {
      player.setPlayerMode(PlayerMode.mediaPlayer);
      player.setReleaseMode(ReleaseMode.stop);
      player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
          ),
        ),
      );
    } catch (error) {
      debugPrint('Voice AudioPlayer init config skipped: $error');
    }
    _player = player;
    return player;
  }

  String _clipUrl(VoiceClipKind kind, String audioId) {
    final base = _config.apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return '$base/v1/content/audio/${kind.segment}/$audioId.m4a?$voiceAudioUrlVersionQuery';
  }

  Future<void> _cleanupLegacyCacheIfNeeded(Directory rootDir) async {
    if (_legacyCacheCleaned) return;
    _legacyCacheCleaned = true;
    final legacyDir = Directory(
      '${rootDir.path}${Platform.pathSeparator}$legacyVoiceAudioCacheFolder',
    );
    await clearVoiceCacheDir(legacyDir);
  }

  Future<File?> _resolveCachedFile(String wordKey, VoiceClipKind kind) async {
    if (_disposed || !_config.isEnabled || kIsWeb) return null;
    final trimmed = wordKey.trim();
    if (trimmed.isEmpty) return null;

    final audioId = computeCuhelaAudioId(trimmed);
    final cacheKey = '${kind.segment}/$audioId';
    if (_missingKeys.contains(cacheKey)) return null;

    final pending = _inflight[cacheKey];
    if (pending != null) return pending;

    final future = _fetchAndCache(audioId, kind, cacheKey);
    _inflight[cacheKey] = future;
    try {
      return await future;
    } finally {
      _inflight.remove(cacheKey);
    }
  }

  Future<File?> _fetchAndCache(
    String audioId,
    VoiceClipKind kind,
    String cacheKey,
  ) async {
    try {
      final rootDir = await _cacheDirResolver();
      await _cleanupLegacyCacheIfNeeded(rootDir);
      final subDir = Directory(
        '${rootDir.path}${Platform.pathSeparator}$voiceAudioCacheFolder'
        '${Platform.pathSeparator}${kind.segment}',
      );
      final target = File('${subDir.path}${Platform.pathSeparator}$audioId.m4a');
      if (await target.exists() && await target.length() > 0) {
        return target;
      }

      final resp = await _client
          .get(Uri.parse(_clipUrl(kind, audioId)))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 404) {
        _missingKeys.add(cacheKey);
        return null;
      }
      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) {
        return null;
      }
      await subDir.create(recursive: true);
      final tmp = File('${target.path}.tmp');
      await tmp.writeAsBytes(resp.bodyBytes, flush: true);
      await tmp.rename(target.path);
      _writesSincePrune += 1;
      if (_writesSincePrune >= pruneEveryNWrites) {
        _writesSincePrune = 0;
        final audioRoot = Directory(
          '${rootDir.path}${Platform.pathSeparator}$voiceAudioCacheFolder',
        );
        await pruneVoiceCache(
          audioRoot,
          maxBytes: maxCacheBytes,
          keepPaths: {target.path},
        );
      }
      return target;
    } catch (error) {
      debugPrint('Voice clip fetch skipped ($cacheKey): $error');
      return null;
    }
  }

  Future<Source?> _sourceFor(String wordKey, VoiceClipKind kind) async {
    final trimmed = wordKey.trim();
    if (trimmed.isEmpty) return null;
    if (kind == VoiceClipKind.initialLetter) {
      final asset = resolveTurkishInitialLetterAsset(trimmed);
      return asset == null ? null : AssetSource(asset);
    }
    if (!_config.isEnabled) return null;
    if (kIsWeb) {
      final audioId = computeCuhelaAudioId(trimmed);
      if (_missingKeys.contains('${kind.segment}/$audioId')) return null;
      return UrlSource(_clipUrl(kind, audioId));
    }
    final file = await _resolveCachedFile(trimmed, kind);
    if (file == null) return null;
    return DeviceFileSource(file.path);
  }

  Future<void> _playSource(
    Source source, {
    required int epoch,
    required bool waitComplete,
  }) async {
    if (_disposed || epoch != _playEpoch) return;
    final custom = _customPlayer;
    if (custom != null) {
      await custom(source, waitComplete: waitComplete);
      return;
    }

    Completer<void>? completer;
    StreamSubscription<void>? sub;

    await _serializedPlayerOp(() async {
      if (_disposed || epoch != _playEpoch) return;
      final player = _ensurePlayer();
      try {
        await player.stop();
        if (_disposed || epoch != _playEpoch) return;
        if (waitComplete) {
          final c = Completer<void>();
          completer = c;
          _activeWaiter = c;
          sub = player.onPlayerComplete.listen((_) {
            if (epoch == _playEpoch && !c.isCompleted) {
              c.complete();
            }
          });
        }
        await player.play(source, volume: 0.92);
        if (_disposed || epoch != _playEpoch) {
          await player.stop();
          final c = completer;
          if (c != null && !c.isCompleted) c.complete();
        }
      } catch (error) {
        debugPrint('Voice clip playback skipped: $error');
        final c = completer;
        if (c != null && !c.isCompleted) c.complete();
      }
    });

    if (completer == null) return;
    try {
      await completer!.future.timeout(
        const Duration(seconds: 12),
        onTimeout: () {},
      );
    } finally {
      await sub?.cancel();
      if (_activeWaiter == completer) _activeWaiter = null;
    }
  }

  int _beginNewEpoch() {
    _playEpoch += 1;
    final waiter = _activeWaiter;
    if (waiter != null && !waiter.isCompleted) waiter.complete();
    _activeWaiter = null;
    return _playEpoch;
  }

  Future<void> _stopPlayerOnly() async {
    if (_customPlayer != null || _player == null) return;
    await _serializedPlayerOp(() async {
      try {
        await _player?.stop();
      } catch (_) {}
    });
  }

  Future<void> _interruptPlayback() async {
    _beginNewEpoch();
    await _stopPlayerOnly();
  }

  @override
  Future<void> prefetchWords(Iterable<String> wordKeys) async {
    if (_disposed || !_config.isEnabled || kIsWeb) return;
    final tasks = <(String, VoiceClipKind)>[];
    final seen = <String>{};
    for (final key in wordKeys) {
      final trimmed = key.trim();
      if (trimmed.isEmpty || !seen.add(trimmed)) continue;
      tasks.add((trimmed, VoiceClipKind.meaning));
      tasks.add((trimmed, VoiceClipKind.word));
    }
    for (var i = 0; i < tasks.length; i += 2) {
      if (_disposed) return;
      final chunk = tasks.skip(i).take(2);
      await Future.wait(
        chunk.map((item) => _resolveCachedFile(item.$1, item.$2)),
      );
    }
  }

  @override
  Future<void> playClip(
    String wordKey,
    VoiceClipKind kind, {
    bool waitComplete = false,
  }) async {
    if (_disposed) return;
    final epoch = _beginNewEpoch();
    await _stopPlayerOnly();
    if (_disposed || epoch != _playEpoch) return;
    final source = await _sourceFor(wordKey, kind);
    if (source == null || _disposed || epoch != _playEpoch) return;
    await _playSource(source, epoch: epoch, waitComplete: waitComplete);
  }

  @override
  Future<void> playSequence(
    List<(String wordKey, VoiceClipKind kind)> clips, {
    Duration gap = const Duration(milliseconds: 350),
  }) async {
    if (_disposed || clips.isEmpty) return;
    final epoch = _beginNewEpoch();
    await _stopPlayerOnly();
    for (var i = 0; i < clips.length; i++) {
      if (_disposed || epoch != _playEpoch) return;
      final (key, kind) = clips[i];
      final source = await _sourceFor(key, kind);
      if (source == null || _disposed || epoch != _playEpoch) continue;
      await _playSource(source, epoch: epoch, waitComplete: true);
      if (i + 1 < clips.length && !_disposed && epoch == _playEpoch) {
        await Future<void>.delayed(gap);
      }
    }
  }

  @override
  Future<void> stop() => _interruptPlayback();

  @override
  Future<void> clearCache() async {
    _missingKeys.clear();
    _writesSincePrune = 0;
    if (kIsWeb) return;
    try {
      final rootDir = await _cacheDirResolver();
      final audioRoot = Directory(
        '${rootDir.path}${Platform.pathSeparator}$voiceAudioCacheFolder',
      );
      await clearVoiceCacheDir(audioRoot);
    } catch (_) {}
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _playEpoch += 1;
    final waiter = _activeWaiter;
    if (waiter != null && !waiter.isCompleted) waiter.complete();
    _player?.dispose();
    _player = null;
  }
}
