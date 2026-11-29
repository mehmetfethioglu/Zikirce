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
    canvas: Color(0xFFFCFBF8),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF4F1EA),
    border: Color(0xFFE3DDD0),
    ink: Color(0xFF1B1917),
    inkMuted: Color(0xFF6B655B),
    accent: Color(0xFF53968C),
    accentSoft: Color(0xFFE4F3F0),
    warm: Color(0xFFE59A1A),
    warmSoft: Color(0xFFFFF4DC),
    danger: Color(0xFFEB5E37),
    tileEmpty: Color(0xFFFFFFFF),
    tileFilled: Color(0xFF53968C),
    tileRevealed: Color(0xFFF1E8D7),
    arenaGold: Color(0xFFF6C636),
    arenaGoldDeep: Color(0xFFEDA61E),
    coral: Color(0xFFEB5E37),
    sand: Color(0xFFD5B184),
    inkOutline: Color(0xFF1B1917),
  );

  static const dark = AppPalette(
    canvas: Color(0xFF151412),
    surface: Color(0xFF201E1B),
    surfaceMuted: Color(0xFF2B2824),
    border: Color(0xFF3C3831),
    ink: Color(0xFFF3EFE6),
    inkMuted: Color(0xFFA29A8D),
    accent: Color(0xFF6BB7AC),
    accentSoft: Color(0xFF1F3532),
    warm: Color(0xFFF2B63D),
    warmSoft: Color(0xFF362A16),
    danger: Color(0xFFF27550),
    tileEmpty: Color(0xFF26231F),
    tileFilled: Color(0xFF6BB7AC),
    tileRevealed: Color(0xFF342F28),
    arenaGold: Color(0xFFD69E24),
    arenaGoldDeep: Color(0xFF9C6B11),
    coral: Color(0xFFF27550),
    sand: Color(0xFF9B7D57),
    inkOutline: Color(0xFFEBE4D6),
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
