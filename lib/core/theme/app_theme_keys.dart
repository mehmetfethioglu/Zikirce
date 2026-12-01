/// Tema anahtar sabitleri ve güvenli normalize yardımcıları (0 iç bağımlılık).
class AppThemeKeys {
  static const String system = 'system';
  static const String greenLight = 'greenLight';
  static const String creamLight = 'creamLight';
  static const String dark = 'dark';
  static const String oledBlack = 'oledBlack';
  static const String highContrast = 'highContrast';

  static const List<String> all = [
    system,
    greenLight,
    creamLight,
    dark,
    oledBlack,
    highContrast,
  ];

  /// Safely normalizes any theme value (int, string int, legacy MAUI names, Turkish names, or null)
  /// into a deterministic AppThemeKeys constant.
  static String normalize(dynamic value) {
    if (value == null) return system;

    if (value is int) {
      switch (value) {
        case 0:
          return system;
        case 1:
          return greenLight;
        case 2:
          return creamLight;
        case 3:
          return dark;
        case 4:
          return oledBlack;
        case 5:
          return highContrast;
        default:
          return system;
      }
    }

    final str = value.toString().trim();
    if (str.isEmpty) return system;

    if (all.contains(str)) return str;

    switch (str) {
      case '0':
        return system;
      case '1':
        return greenLight;
      case '2':
        return creamLight;
      case '3':
        return dark;
      case '4':
        return oledBlack;
      case '5':
        return highContrast;
    }

    final lower = str.toLowerCase();
    switch (lower) {
      case 'system':
      case 'sistem':
        return system;
      case 'greenlight':
      case 'acikyesil':
      case 'açık yeşil':
      case 'light':
      case 'parchmentlight':
        return greenLight;
      case 'creamlight':
      case 'acikkrem':
      case 'açık krem':
      case 'açık':
      case 'acik':
        return creamLight;
      case 'dark':
      case 'koyu':
      case 'midnightgold':
      case 'emeralddark':
        return dark;
      case 'oledblack':
      case 'oled / siyah':
      case 'oled siyah':
      case 'oled':
      case 'siyah':
        return oledBlack;
      case 'highcontrast':
      case 'yüksek kontrast':
      case 'yuksekkontrast':
        return highContrast;
      default:
        return system;
    }
  }

  /// Safely normalizes light subtheme values.
  static String normalizeSubTheme(dynamic value) {
    if (value == null) return greenLight;
    if (value is int) {
      return (value == 1) ? creamLight : greenLight;
    }
    final str = value.toString().trim();
    if (str == '1' ||
        str == creamLight ||
        str.toLowerCase() == 'açık krem' ||
        str.toLowerCase() == 'acikkrem') {
      return creamLight;
    }
    return greenLight;
  }

  /// Converts key to integer index for legacy / backup serialization
  static int toInt(String key) {
    switch (normalize(key)) {
      case system:
        return 0;
      case greenLight:
        return 1;
      case creamLight:
        return 2;
      case dark:
        return 3;
      case oledBlack:
        return 4;
      case highContrast:
        return 5;
      default:
        return 0;
    }
  }

  static int subThemeToInt(String key) {
    return normalizeSubTheme(key) == creamLight ? 1 : 0;
  }

  static String getDisplayName(String key) {
    switch (normalize(key)) {
      case system:
        return 'Sistem';
      case greenLight:
        return 'Açık Yeşil';
      case creamLight:
        return 'Açık Krem';
      case dark:
        return 'Koyu';
      case oledBlack:
        return 'OLED Siyah';
      case highContrast:
        return 'Yüksek Kontrast';
      default:
        return 'Sistem';
    }
  }

  static String getKeyFromDisplayName(String displayName) {
    return normalize(displayName);
  }
}
