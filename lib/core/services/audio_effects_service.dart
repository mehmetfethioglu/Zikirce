import 'package:flutter/services.dart';

class AudioEffectsService {
  static void playTileSelectSound() {
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  static void playWordSolvedSound() {
    try {
      HapticFeedback.mediumImpact();
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  static void playCoinCollectSound() {
    try {
      HapticFeedback.lightImpact();
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  static void playBuildingUpgradeSound() {
    try {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    } catch (_) {}
  }
}
