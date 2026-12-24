/// Paylaşım kartları ve metin çıktıları için merkezi Zikirce marka ve indirme bağlantısı sabitleri.
abstract final class ZikirceShareBranding {
  static const String downloadUrl =
      'https://mehmetfethioglu.github.io/akarworks/zikirce/';

  static String footerSubtitle(bool isTr) =>
      isTr ? 'Reklamsız İbadet Asistanı' : 'Ad-Free Worship Companion';

  static String buildShareCaption({
    required bool isTr,
    required String quoteText,
    required String quoteSource,
    String? greeting,
    String? arabicText,
    bool includeArabic = false,
  }) {
    final buffer = StringBuffer();
    if (greeting != null && greeting.trim().isNotEmpty) {
      buffer.write('✨ ${greeting.trim()}\n');
      if (includeArabic) buffer.write('\n');
    }
    if (includeArabic && arabicText != null && arabicText.trim().isNotEmpty) {
      buffer.write('${arabicText.trim()}\n\n');
    }
    buffer.write('“$quoteText” ');
    if (includeArabic) {
      buffer.write('\n📖 ($quoteSource)\n\n');
    } else {
      buffer.write('($quoteSource)\n');
    }
    buffer.write(
      isTr
          ? '🌿 Zikirce — Reklamsız Zikir, Kur\'an & Namaz\n$downloadUrl'
          : '🌿 Zikirce — Ad-Free Dhikr, Quran & Prayer\n$downloadUrl',
    );
    return buffer.toString();
  }
}
