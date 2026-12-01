import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/utils/pref_utils.dart';

/// Quick settings persistent state (Sound, Vibration, Infinite Mode).
class ZikirQuickSettingsState {
  final bool isSoundEnabled;
  final bool isVibrationEnabled;
  final bool isInfiniteMode;

  const ZikirQuickSettingsState({
    this.isSoundEnabled = true,
    this.isVibrationEnabled = true,
    this.isInfiniteMode = false,
  });

  ZikirQuickSettingsState copyWith({
    bool? isSoundEnabled,
    bool? isVibrationEnabled,
    bool? isInfiniteMode,
  }) {
    return ZikirQuickSettingsState(
      isSoundEnabled: isSoundEnabled ?? this.isSoundEnabled,
      isVibrationEnabled: isVibrationEnabled ?? this.isVibrationEnabled,
      isInfiniteMode: isInfiniteMode ?? this.isInfiniteMode,
    );
  }
}

class ZikirQuickSettingsNotifier
    extends StateNotifier<ZikirQuickSettingsState> {
  ZikirQuickSettingsNotifier() : super(const ZikirQuickSettingsState()) {
    _load();
  }

  static const String _soundKey = 'zikir_quick_sound_enabled';
  static const String _vibrationKey = 'zikir_quick_vibration_enabled';
  static const String _infiniteKey = 'zikir_quick_infinite_mode';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = state.copyWith(
        isSoundEnabled: PrefUtils.getBoolFromKeys(
          prefs,
          [_soundKey, 'vibration_sound_enabled', 'sound_enabled'],
          true,
        ),
        isVibrationEnabled: PrefUtils.getBoolFromKeys(
          prefs,
          [_vibrationKey, 'vibration_enabled'],
          true,
        ),
        isInfiniteMode: PrefUtils.getBool(prefs, _infiniteKey, false),
      );
    } catch (e) {
      debugPrint('[ZikirQuickSettingsNotifier] _load error: $e');
    }
  }

  Future<void> toggleSound() async {
    final next = !state.isSoundEnabled;
    state = state.copyWith(isSoundEnabled: next);
    try {
      await (await SharedPreferences.getInstance()).setBool(_soundKey, next);
    } catch (e) {
      debugPrint('[ZikirQuickSettingsNotifier] toggleSound error: $e');
    }
  }

  Future<void> toggleVibration() async {
    final next = !state.isVibrationEnabled;
    state = state.copyWith(isVibrationEnabled: next);
    try {
      await (await SharedPreferences.getInstance())
          .setBool(_vibrationKey, next);
    } catch (e) {
      debugPrint('[ZikirQuickSettingsNotifier] toggleVibration error: $e');
    }
  }

  Future<void> toggleInfiniteMode() async {
    final next = !state.isInfiniteMode;
    state = state.copyWith(isInfiniteMode: next);
    try {
      await (await SharedPreferences.getInstance()).setBool(_infiniteKey, next);
    } catch (e) {
      debugPrint('[ZikirQuickSettingsNotifier] toggleInfiniteMode error: $e');
    }
  }
}

final zikirQuickSettingsProvider =
    StateNotifierProvider<ZikirQuickSettingsNotifier, ZikirQuickSettingsState>(
  (ref) => ZikirQuickSettingsNotifier(),
);

/// Bird reward event signal for UI dialog.
class BirdRewardEvent {
  final String birdName;
  final String lottieAsset;
  final String title;
  final String description;
  final int xpGained;

  BirdRewardEvent({
    required this.birdName,
    required this.lottieAsset,
    required this.title,
    required this.description,
    required this.xpGained,
  });
}

final birdRewardEventProvider = StateProvider<BirdRewardEvent?>((ref) => null);
final isZikirFocusModeProvider = StateProvider<bool>((ref) => false);
