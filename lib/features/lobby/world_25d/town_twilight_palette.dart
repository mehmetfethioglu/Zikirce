import 'package:flutter/material.dart';

/// Single source of truth for Yol A ("Alacakaranlık / Kandilli İlim Şehri")
/// colors, twilight map grading matrix, and petroleum-glass HUD tokens.
abstract final class TownTwilightPalette {
  /// Deep petroleum-twilight perimeter gradient stops for the 2.5D town canvas.
  static const Color groundTop = Color(0xFF213336);
  static const Color groundMid = Color(0xFF2A3E3F);
  static const Color groundLow = Color(0xFF24373A);
  static const Color edgeBlend = Color(0xFF2A3E3F);

  /// Interior courtyard backdrop stops matching [SessionArenaBackdrop].
  static const Color courtyardTop = Color(0xFF12262C);
  static const Color courtyardMid = Color(0xFF1B363E);
  static const Color courtyardBottom = Color(0xFF152C33);

  /// Petroleum-glass HUD tokens shared by Dynamic Island, Lobby buttons, and Medrese chrome.
  static const Color hudBg = Color(0xEE183138);
  static const Color hudSurface = Color(0xF01F3E47);
  static const Color hudBorder = Color(0xFF39616D);
  static const Color hudBorderActive = Color(0xFFE7A84E);
  static const Color hudText = Color(0xFFFAF1DC);
  static const Color hudTextMuted = Color(0xFFB3C7CC);

  /// Luminous accents matching [SessionArenaBackdrop] & [MatrixLetterTile].
  static const Color gold = Color(0xFFE7A84E);
  static const Color goldSoft = Color(0xFFF6E2B3);
  static const Color emerald = Color(0xFF3E8E7E);
  static const Color emeraldGlow = Color(0xFF4FB09C);
  static const Color coral = Color(0xFFE37A3C);

  /// Color-grading matrix shifting sunlit olive grass (`#A6B479`) into deep
  /// twilight petroleum (`#2A3E3F`) while preserving warm limestone & turquoise highlights.
  static const List<double> twilightMatrix = <double>[
    0.78, -0.22, 0.00, 0.0, -48.0,
    0.10, 0.42, 0.02, 0.0, -32.0,
    -0.12, 0.16, 0.50, 0.0, -6.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ];

  static const ColorFilter mapTwilightFilter = ColorFilter.matrix(twilightMatrix);
}
