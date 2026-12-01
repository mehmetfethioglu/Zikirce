/// Kıble mesafe biçimlendirme yardımcısı (0 iç bağımlılık — saf katman).
String formatQiblaKm(double km, {required bool isTurkish}) {
  final rounded = km.round();
  final str = rounded.toString();
  final sep = isTurkish ? '.' : ',';
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final revIdx = str.length - i;
    if (i > 0 && revIdx % 3 == 0) {
      buf.write(sep);
    }
    buf.write(str[i]);
  }
  return '${buf.toString()} km';
}
