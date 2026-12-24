import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Captures 16 kHz mono PCM16 microphone audio and keeps a bounded in-memory buffer
/// (max 120s) for temporary on-demand self-playback without persistent storage.
class PcmAudioStreamCapture {
  static const int sampleRate = 16000;
  static const int numChannels = 1;
  static const int maxBufferedSeconds = 120;
  static const int _maxBufferedBytes = sampleRate * 2 * maxBufferedSeconds;

  final AudioRecorder _recorder = AudioRecorder();
  // Cancelled deterministically in stop() and dispose().
  // ignore: cancel_subscriptions
  StreamSubscription<Uint8List>? _streamSub;
  final BytesBuilder _sessionPcm = BytesBuilder(copy: false);
  String? _lastTempWavPath;
  bool _isCapturing = false;
  bool _isDisposed = false;

  bool get isCapturing => _isCapturing;
  bool get hasSessionAudio => _sessionPcm.length > 0;

  /// Converts little-endian PCM16 bytes into normalized float32 samples `[-1.0, 1.0]`.
  static Float32List pcm16ToFloat32(Uint8List bytes) {
    final sampleCount = bytes.length ~/ 2;
    if (sampleCount == 0) return Float32List(0);
    final data = ByteData.sublistView(bytes, 0, sampleCount * 2);
    final out = Float32List(sampleCount);
    for (var i = 0; i < sampleCount; i++) {
      out[i] = data.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }

  /// Computes RMS energy (`0.0..1.0`) for normalized float32 samples.
  static double computeRms(Float32List samples) {
    if (samples.isEmpty) return 0.0;
    var sumSq = 0.0;
    for (var i = 0; i < samples.length; i++) {
      final s = samples[i];
      sumSq += s * s;
    }
    return sqrt(sumSq / samples.length).clamp(0.0, 1.0);
  }

  Future<bool> start({
    required void Function(Float32List samples, double rms) onChunk,
    void Function(Object error)? onError,
  }) async {
    if (_isDisposed) return false;
    await stop();
    await deleteTempWav();
    _sessionPcm.clear();

    try {
      final granted = await _recorder.hasPermission();
      if (!granted || _isDisposed) return false;

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: sampleRate,
          numChannels: numChannels,
        ),
      );
      _isCapturing = true;
      _streamSub = stream.listen(
        (Uint8List bytes) {
          if (_isDisposed || bytes.isEmpty) return;
          if (_sessionPcm.length + bytes.length <= _maxBufferedBytes) {
            _sessionPcm.add(bytes);
          }
          final floats = pcm16ToFloat32(bytes);
          if (floats.isNotEmpty) {
            onChunk(floats, computeRms(floats));
          }
        },
        onError: (Object err) {
          debugPrint('[PcmAudioStreamCapture] stream error: $err');
          onError?.call(err);
        },
      );
      return true;
    } catch (e) {
      debugPrint('[PcmAudioStreamCapture] start error: $e');
      _isCapturing = false;
      onError?.call(e);
      return false;
    }
  }

  Future<void> stop() async {
    _isCapturing = false;
    final sub = _streamSub;
    _streamSub = null;
    await sub?.cancel();
    try {
      if (!_isDisposed && await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (e) {
      debugPrint('[PcmAudioStreamCapture] stop error: $e');
    }
  }

  /// Writes the bounded in-memory PCM session buffer to a temporary WAV file for playback.
  Future<String?> writeSessionWavToTemp() async {
    if (_sessionPcm.length == 0) return null;
    try {
      await deleteTempWav();
      final tempDir = await getTemporaryDirectory();
      final filePath = p.join(
        tempDir.path,
        'hifz_session_preview_${DateTime.now().millisecondsSinceEpoch}.wav',
      );
      final pcmBytes = _sessionPcm.toBytes();
      final wavBytes = _encodeWav16(pcmBytes);
      await File(filePath).writeAsBytes(wavBytes, flush: true);
      _lastTempWavPath = filePath;
      return filePath;
    } catch (e) {
      debugPrint('[PcmAudioStreamCapture] writeSessionWavToTemp error: $e');
      return null;
    }
  }

  Future<void> deleteTempWav() async {
    final path = _lastTempWavPath;
    _lastTempWavPath = null;
    if (path == null) return;
    try {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    } catch (e) {
      debugPrint('[PcmAudioStreamCapture] deleteTempWav error: $e');
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await stop();
    _sessionPcm.clear();
    await deleteTempWav();
    try {
      await _recorder.dispose();
    } catch (e) {
      debugPrint('[PcmAudioStreamCapture] recorder dispose error: $e');
    }
  }

  static Uint8List _encodeWav16(Uint8List pcmBytes) {
    final dataLen = pcmBytes.length;
    final header = ByteData(44);
    // RIFF header
    header.setUint8(0, 0x52); // R
    header.setUint8(1, 0x49); // I
    header.setUint8(2, 0x46); // F
    header.setUint8(3, 0x46); // F
    header.setUint32(4, 36 + dataLen, Endian.little);
    header.setUint8(8, 0x57); // W
    header.setUint8(9, 0x41); // A
    header.setUint8(10, 0x56); // V
    header.setUint8(11, 0x45); // E
    // fmt chunk
    header.setUint8(12, 0x66); // f
    header.setUint8(13, 0x6D); // m
    header.setUint8(14, 0x74); // t
    header.setUint8(15, 0x20); // space
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // audio format PCM
    header.setUint16(22, numChannels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * numChannels * 2, Endian.little);
    header.setUint16(32, numChannels * 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    // data chunk
    header.setUint8(36, 0x64); // d
    header.setUint8(37, 0x61); // a
    header.setUint8(38, 0x74); // t
    header.setUint8(39, 0x61); // a
    header.setUint32(40, dataLen, Endian.little);

    final out = Uint8List(44 + dataLen);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataLen, pcmBytes);
    return out;
  }
}
