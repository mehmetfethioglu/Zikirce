import 'package:flutter/material.dart';

import '../../data/models/shop_item.dart';

/// Playful game-first color tokens supporting light and dark themes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accentSoft,
    required this.warm,
    required this.warmSoft,
    required this.danger,
    required this.tileEmpty,
    required this.tileFilled,
    required this.tileRevealed,
    required this.arenaGold,
    required this.arenaGoldDeep,
    required this.coral,
    required this.sand,
    required this.inkOutline,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color accent;
  final Color accentSoft;
  final Color warm;
  final Color warmSoft;
  final Color danger;
  final Color tileEmpty;
  final Color tileFilled;
  final Color tileRevealed;
  final Color arenaGold;
  final Color arenaGoldDeep;
  final Color coral;
  final Color sand;
  final Color inkOutline;

  static const light = AppPalette(
    canvas: Color(0xFFFDF7E7),
    surface: Color(0xFFFFFDF8),
    surfaceMuted: Color(0xFFF6E2B3),
    border: Color(0xFFDFC797),
    ink: Color(0xFF1B363E),
    inkMuted: Color(0xFF4F6F78),
    accent: Color(0xFF3E8E7E),
    accentSoft: Color(0xFFDEF0EC),
    warm: Color(0xFFE7A84E),
    warmSoft: Color(0xFFFDF0D2),
    danger: Color(0xFFD96C2C),
    tileEmpty: Color(0xFFFFFDF8),
    tileFilled: Color(0xFF3E8E7E),
    tileRevealed: Color(0xFFF6E2B3),
    arenaGold: Color(0xFFF6E2B3),
    arenaGoldDeep: Color(0xFFE7A84E),
    coral: Color(0xFFD96C2C),
    sand: Color(0xFFE7A84E),
    inkOutline: Color(0xFF274C56),
  );

  static const dark = AppPalette(
    canvas: Color(0xFF162C33),
    surface: Color(0xFF203D46),
    surfaceMuted: Color(0xFF274C56),
    border: Color(0xFF39616D),
    ink: Color(0xFFFAF1DC),
    inkMuted: Color(0xFFB3C7CC),
    accent: Color(0xFF4FB09C),
    accentSoft: Color(0xFF1E4442),
    warm: Color(0xFFE7A84E),
    warmSoft: Color(0xFF3C3324),
    danger: Color(0xFFE37A3C),
    tileEmpty: Color(0xFF203D46),
    tileFilled: Color(0xFF4FB09C),
    tileRevealed: Color(0xFF2F545E),
    arenaGold: Color(0xFF274C56),
    arenaGoldDeep: Color(0xFF1B363E),
    coral: Color(0xFFE37A3C),
    sand: Color(0xFFE7A84E),
    inkOutline: Color(0xFFF6E2B3),
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? accent,
    Color? accentSoft,
    Color? warm,
    Color? warmSoft,
    Color? danger,
    Color? tileEmpty,
    Color? tileFilled,
    Color? tileRevealed,
    Color? arenaGold,
    Color? arenaGoldDeep,
    Color? coral,
    Color? sand,
    Color? inkOutline,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      warm: warm ?? this.warm,
      warmSoft: warmSoft ?? this.warmSoft,
      danger: danger ?? this.danger,
      tileEmpty: tileEmpty ?? this.tileEmpty,
      tileFilled: tileFilled ?? this.tileFilled,
      tileRevealed: tileRevealed ?? this.tileRevealed,
      arenaGold: arenaGold ?? this.arenaGold,
      arenaGoldDeep: arenaGoldDeep ?? this.arenaGoldDeep,
      coral: coral ?? this.coral,
      sand: sand ?? this.sand,
      inkOutline: inkOutline ?? this.inkOutline,
    );
  }

  AppPalette withBoardTheme(BoardThemeSpec spec, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final tint = isDark ? spec.tintDark : spec.tintLight;
    final newAccent = isDark ? spec.accentDark : spec.accentLight;
    final soft = Color.lerp(tint, newAccent, isDark ? 0.22 : 0.14)!;
    return copyWith(
      canvas: tint,
      accent: newAccent,
      accentSoft: soft,
      tileFilled: newAccent,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      warm: Color.lerp(warm, other.warm, t)!,
      warmSoft: Color.lerp(warmSoft, other.warmSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      tileEmpty: Color.lerp(tileEmpty, other.tileEmpty, t)!,
      tileFilled: Color.lerp(tileFilled, other.tileFilled, t)!,
      tileRevealed: Color.lerp(tileRevealed, other.tileRevealed, t)!,
      arenaGold: Color.lerp(arenaGold, other.arenaGold, t)!,
      arenaGoldDeep: Color.lerp(arenaGoldDeep, other.arenaGoldDeep, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      sand: Color.lerp(sand, other.sand, t)!,
      inkOutline: Color.lerp(inkOutline, other.inkOutline, t)!,
    );
  }
}

extension AppPaletteBuildContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
