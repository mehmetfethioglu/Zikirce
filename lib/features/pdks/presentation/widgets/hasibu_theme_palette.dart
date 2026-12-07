import 'package:flutter/material.dart';

import '../../domain/pdks_models.dart';

/// Çoklu tema paleti (Açık: Beyaz, Mint, Parşöment, Saman Kağıdı;
/// Koyu: Antrasit, Uzay Gri, OLED Siyahı) — Katman 4 Tek Kaynak (SSOT).
class HasibuPalette extends ThemeExtension<HasibuPalette> {
  final HasibuThemeMode mode;
  final bool isDark;
  final Color bg;
  final Color card;
  final Color subtle;
  final Color chip;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color activeBg;
  final Color activeFg;
  final Color accent;
  final Color accentSoft;

  const HasibuPalette({
    required this.mode,
    required this.isDark,
    required this.bg,
    required this.card,
    required this.subtle,
    required this.chip,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.activeBg,
    required this.activeFg,
    required this.accent,
    required this.accentSoft,
  });

  static const HasibuPalette _lightWhite = HasibuPalette(
    mode: HasibuThemeMode.light,
    isDark: false,
    bg: Color(0xFFF6F8FA),
    card: Color(0xFFFFFFFF),
    subtle: Color(0xFFF1F5F9),
    chip: Color(0xFFE9EFF6),
    border: Color(0xFFDCE3EC),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF8191A6),
    activeBg: Color(0xFF0F172A),
    activeFg: Colors.white,
    accent: Color(0xFF0284C7),
    accentSoft: Color(0xFFE0F2FE),
  );

  static const HasibuPalette _lightMint = HasibuPalette(
    mode: HasibuThemeMode.mint,
    isDark: false,
    bg: Color(0xFFEEF6F2),
    card: Color(0xFFF8FCFA),
    subtle: Color(0xFFE3F0EA),
    chip: Color(0xFFD7EAE1),
    border: Color(0xFFC5DDD1),
    textPrimary: Color(0xFF102A24),
    textSecondary: Color(0xFF3E6158),
    textMuted: Color(0xFF6B8E85),
    activeBg: Color(0xFF0F766E),
    activeFg: Colors.white,
    accent: Color(0xFF0D9488),
    accentSoft: Color(0xFFCCFBF1),
  );

  static const HasibuPalette _lightParchment = HasibuPalette(
    mode: HasibuThemeMode.parchment,
    isDark: false,
    bg: Color(0xFFF5F0E4),
    card: Color(0xFFFCF9F2),
    subtle: Color(0xFFEDE6D5),
    chip: Color(0xFFE6DEC9),
    border: Color(0xFFDDD2BA),
    textPrimary: Color(0xFF231F18),
    textSecondary: Color(0xFF5D5444),
    textMuted: Color(0xFF8B7E68),
    activeBg: Color(0xFF1E3A5F),
    activeFg: Colors.white,
    accent: Color(0xFF9A6B2F),
    accentSoft: Color(0xFFF3E7D2),
  );

  static const HasibuPalette _lightKraft = HasibuPalette(
    mode: HasibuThemeMode.kraft,
    isDark: false,
    bg: Color(0xFFEEE5D5),
    card: Color(0xFFF7F1E6),
    subtle: Color(0xFFE6DBC6),
    chip: Color(0xFFDFD2B8),
    border: Color(0xFFD2C2A4),
    textPrimary: Color(0xFF292117),
    textSecondary: Color(0xFF60513D),
    textMuted: Color(0xFF8C7A62),
    activeBg: Color(0xFF5D462C),
    activeFg: Colors.white,
    accent: Color(0xFF8A5A2B),
    accentSoft: Color(0xFFEDE0CC),
  );

  static const HasibuPalette _darkAnthracite = HasibuPalette(
    mode: HasibuThemeMode.dark,
    isDark: true,
    bg: Color(0xFF14161A),
    card: Color(0xFF1B1E24),
    subtle: Color(0xFF22262E),
    chip: Color(0xFF2A2F3A),
    border: Color(0xFF323846),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF9AA5B4),
    textMuted: Color(0xFF6B7688),
    activeBg: Color(0xFF10B981),
    activeFg: Colors.white,
    accent: Color(0xFF38BDF8),
    accentSoft: Color(0xFF1E3A4C),
  );

  static const HasibuPalette _darkSpaceGray = HasibuPalette(
    mode: HasibuThemeMode.spaceGray,
    isDark: true,
    bg: Color(0xFF1D2028),
    card: Color(0xFF252934),
    subtle: Color(0xFF2C313E),
    chip: Color(0xFF343A49),
    border: Color(0xFF41485A),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFA8B3C5),
    textMuted: Color(0xFF7B879B),
    activeBg: Color(0xFF3B82F6),
    activeFg: Colors.white,
    accent: Color(0xFF60A5FA),
    accentSoft: Color(0xFF233857),
  );

  static const HasibuPalette _darkOled = HasibuPalette(
    mode: HasibuThemeMode.oled,
    isDark: true,
    bg: Color(0xFF000000),
    card: Color(0xFF09090B),
    subtle: Color(0xFF121216),
    chip: Color(0xFF18181D),
    border: Color(0xFF24242B),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF71717A),
    activeBg: Color(0xFF10B981),
    activeFg: Colors.white,
    accent: Color(0xFF38BDF8),
    accentSoft: Color(0xFF102A3A),
  );

  static HasibuPalette forMode(
    HasibuThemeMode mode, {
    Brightness systemBrightness = Brightness.light,
  }) {
    switch (mode) {
      case HasibuThemeMode.light:
        return _lightWhite;
      case HasibuThemeMode.mint:
        return _lightMint;
      case HasibuThemeMode.parchment:
        return _lightParchment;
      case HasibuThemeMode.kraft:
        return _lightKraft;
      case HasibuThemeMode.dark:
        return _darkAnthracite;
      case HasibuThemeMode.spaceGray:
        return _darkSpaceGray;
      case HasibuThemeMode.oled:
        return _darkOled;
      case HasibuThemeMode.system:
        return systemBrightness == Brightness.dark
            ? _darkAnthracite
            : _lightWhite;
    }
  }

  factory HasibuPalette.of(BuildContext context) {
    final ext = Theme.of(context).extension<HasibuPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark
        ? _darkAnthracite
        : _lightWhite;
  }

  @override
  HasibuPalette copyWith({
    HasibuThemeMode? mode,
    bool? isDark,
    Color? bg,
    Color? card,
    Color? subtle,
    Color? chip,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? activeBg,
    Color? activeFg,
    Color? accent,
    Color? accentSoft,
  }) {
    return HasibuPalette(
      mode: mode ?? this.mode,
      isDark: isDark ?? this.isDark,
      bg: bg ?? this.bg,
      card: card ?? this.card,
      subtle: subtle ?? this.subtle,
      chip: chip ?? this.chip,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      activeBg: activeBg ?? this.activeBg,
      activeFg: activeFg ?? this.activeFg,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
    );
  }

  @override
  HasibuPalette lerp(ThemeExtension<HasibuPalette>? other, double t) {
    if (other is! HasibuPalette) return this;
    return HasibuPalette(
      mode: t < 0.5 ? mode : other.mode,
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      card: Color.lerp(card, other.card, t) ?? card,
      subtle: Color.lerp(subtle, other.subtle, t) ?? subtle,
      chip: Color.lerp(chip, other.chip, t) ?? chip,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      activeBg: Color.lerp(activeBg, other.activeBg, t) ?? activeBg,
      activeFg: Color.lerp(activeFg, other.activeFg, t) ?? activeFg,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t) ?? accentSoft,
    );
  }
}

Color attendanceStateColor(DailyAttendanceState state) {
  switch (state) {
    case DailyAttendanceState.present:
      return const Color(0xFF059669);
    case DailyAttendanceState.late:
      return const Color(0xFFD97706);
    case DailyAttendanceState.onLeave:
      return const Color(0xFF0284C7);
    case DailyAttendanceState.sickReport:
      return const Color(0xFF7C3AED);
    case DailyAttendanceState.publicHoliday:
      return const Color(0xFF0EA5E9);
    case DailyAttendanceState.weeklyOff:
      return const Color(0xFF6366F1);
    case DailyAttendanceState.absent:
      return const Color(0xFFDC2626);
    case DailyAttendanceState.terminated:
      return const Color(0xFF64748B);
    case DailyAttendanceState.notYetHired:
      return const Color(0xFF94A3B8);
  }
}
