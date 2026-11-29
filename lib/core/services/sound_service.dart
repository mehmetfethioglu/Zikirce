import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum GameSound { tap, found, bonus, invalid, tick, victory }

enum BgmMood { none, calm, tension, urgent }

abstract interface class SoundService {
  Future<void> play(GameSound sound);
  Future<void> playTileNote(int stepIndex);
  Future<void> setBgmMood(BgmMood mood);
  Future<void> pauseBgm();
  Future<void> resumeBgm();
  void dispose();
}

class NoopSoundService implements SoundService {
  const NoopSoundService();

  @override
  Future<void> play(GameSound sound) async {}

  @override
  Future<void> playTileNote(int stepIndex) async {}

  @override
  Future<void> setBgmMood(BgmMood mood) async {}

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<void> resumeBgm() async {}

  @override
  void dispose() {}
}

class AudioPlayersSoundService implements SoundService {
  AudioPlayersSoundService() {
    final context = AudioContext(
      android: const AudioContextAndroid(
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.ambient,
      ),
    );
    for (final s in GameSound.values) {
      final player = AudioPlayer();
      try {
        player.setPlayerMode(PlayerMode.lowLatency);
        player.setReleaseMode(ReleaseMode.stop);
        player.setAudioContext(context);
      } catch (error) {
        debugPrint('AudioPlayer init config skipped ($s): $error');
      }
      _players[s] = player;
    }

    _bgmPlayer = AudioPlayer();
    try {
      _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      _bgmPlayer.setAudioContext(context);
    } catch (error) {
      debugPrint('BGM AudioPlayer init config skipped: $error');
    }
  }

  static const List<double> _pentatonicRates = [
    1.00,
    1.12,
    1.26,
    1.50,
    1.68,
    2.00,
  ];

  final Map<GameSound, AudioPlayer> _players = {};
  late final AudioPlayer _bgmPlayer;
  BgmMood _currentMood = BgmMood.none;
  bool _disposed = false;

  static String _assetFor(GameSound sound) {
    return switch (sound) {
      GameSound.tap => 'audio/tap.wav',
      GameSound.found => 'audio/found.wav',
      GameSound.bonus => 'audio/bonus.wav',
      GameSound.invalid => 'audio/invalid.wav',
      GameSound.tick => 'audio/tick.wav',
      GameSound.victory => 'audio/victory.wav',
    };
  }

  @override
  Future<void> play(GameSound sound) async {
    if (_disposed) return;
    final player = _players[sound];
    if (player == null) return;
    try {
      await player.stop();
      await player.setPlaybackRate(1.0);
      await player.play(AssetSource(_assetFor(sound)), volume: 0.7);
    } catch (error) {
      debugPrint('Sound playback skipped ($sound): $error');
    }
  }

  @override
  Future<void> playTileNote(int stepIndex) async {
    if (_disposed) return;
    final player = _players[GameSound.tap];
    if (player == null) return;
    final clamped = stepIndex.clamp(0, _pentatonicRates.length - 1);
    final rate = _pentatonicRates[clamped];
    try {
      await player.stop();
      await player.setPlaybackRate(rate);
      await player.play(AssetSource('audio/tap.wav'), volume: 0.55);
    } catch (error) {
      debugPrint('Tile note playback skipped ($stepIndex): $error');
    }
  }

  @override
  Future<void> setBgmMood(BgmMood mood) async {
    if (_disposed || mood == _currentMood) return;
    _currentMood = mood;
    try {
      if (mood == BgmMood.none) {
        await _bgmPlayer.stop();
        return;
      }
      final isCalm = mood == BgmMood.calm;
      final asset = isCalm ? 'audio/bgm_calm.wav' : 'audio/bgm_tension.wav';
      final volume = switch (mood) {
        BgmMood.none => 0.0,
        BgmMood.calm => 0.22,
        BgmMood.tension => 0.26,
        BgmMood.urgent => 0.32,
      };
      final rate = mood == BgmMood.urgent ? 1.08 : 1.0;

      await _bgmPlayer.stop();
      await _bgmPlayer.setPlaybackRate(rate);
      await _bgmPlayer.play(AssetSource(asset), volume: volume);
    } catch (error) {
      debugPrint('BGM mood transition skipped ($mood): $error');
    }
  }

  @override
  Future<void> pauseBgm() async {
    if (_disposed || _currentMood == BgmMood.none) return;
    try {
      await _bgmPlayer.pause();
    } catch (error) {
      debugPrint('BGM pause skipped: $error');
    }
  }

  @override
  Future<void> resumeBgm() async {
    if (_disposed || _currentMood == BgmMood.none) return;
    try {
      await _bgmPlayer.resume();
    } catch (error) {
      debugPrint('BGM resume skipped: $error');
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _bgmPlayer.dispose();
    for (final player in _players.values) {
      player.dispose();
    }
    _players.clear();
  }
}
