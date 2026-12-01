/// Rahle üzerindeki tek bir yaprağın (Sol veya Sağ yaprak) veri modeli.
class RahleSpreadLeafData {
  final int pageNumber;
  final int leafIndex;
  final int totalLeavesForPage;
  final String headerTitle;
  final String subtitle;
  final String arabicText;
  final String bodyText;
  final String footerReference;

  const RahleSpreadLeafData({
    required this.pageNumber,
    this.leafIndex = 1,
    this.totalLeavesForPage = 1,
    this.headerTitle = '',
    this.subtitle = '',
    this.arabicText = '',
    this.bodyText = '',
    this.footerReference = '',
  });

  bool get isMultiLeaf => totalLeavesForPage > 1;

  String get leafBadgeLabel => totalLeavesForPage > 1
      ? 'Sayfa $pageNumber • Yaprak $leafIndex/$totalLeavesForPage'
      : 'Sayfa $pageNumber';
}

/// Uzun bir veritabanı sayfasını paragraf ve cümle bütünlüğünü bozmadan
/// dikey kaydırma (scroll) gerektirmeyen Rahle yapraklarına bölen yardımcı sınıf.
class RahlePageTextChunker {
  const RahlePageTextChunker._();

  static List<RahleSpreadLeafData> chunkPage({
    required String turkishText,
    String arabicText = '',
    required int pageNumber,
    String headerTitle = '',
    String subtitle = '',
    String reference = '',
    int maxCharsPerLeaf = 920,
  }) {
    final cleanedTurkish = turkishText
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    final cleanedArabic = arabicText.trim();
    final safeMaxChars = maxCharsPerLeaf.clamp(320, 2400);

    if (cleanedTurkish.isEmpty) {
      return <RahleSpreadLeafData>[
        RahleSpreadLeafData(
          pageNumber: pageNumber,
          headerTitle: headerTitle,
          subtitle: subtitle,
          arabicText: cleanedArabic,
          footerReference: reference,
        ),
      ];
    }

    final firstLeafCapacity = cleanedArabic.isNotEmpty
        ? (safeMaxChars - (cleanedArabic.length * 0.55).round())
            .clamp(340, safeMaxChars)
        : safeMaxChars;

    if (cleanedTurkish.length <= firstLeafCapacity) {
      return <RahleSpreadLeafData>[
        RahleSpreadLeafData(
          pageNumber: pageNumber,
          headerTitle: headerTitle,
          subtitle: subtitle,
          arabicText: cleanedArabic,
          bodyText: cleanedTurkish,
          footerReference: reference,
        ),
      ];
    }

    final chunks = _buildChunks(cleanedTurkish, firstLeafCapacity, safeMaxChars);
    final total = chunks.length;
    return List<RahleSpreadLeafData>.generate(total, (index) {
      return RahleSpreadLeafData(
        pageNumber: pageNumber,
        leafIndex: index + 1,
        totalLeavesForPage: total,
        headerTitle: headerTitle,
        subtitle: subtitle,
        arabicText: index == 0 ? cleanedArabic : '',
        bodyText: chunks[index],
        footerReference: reference,
      );
    });
  }

  static List<String> _buildChunks(
    String cleanedTurkish,
    int firstLeafCapacity,
    int safeMaxChars,
  ) {
    final chunks = <String>[];
    final buffer = StringBuffer();
    final paragraphs = cleanedTurkish.split(RegExp(r'\n\s*\n'));

    for (final rawPara in paragraphs) {
      final para = rawPara.trim();
      if (para.isEmpty) continue;
      _appendParagraph(para, chunks, buffer, firstLeafCapacity, safeMaxChars);
    }

    _flushBuffer(chunks, buffer);
    if (chunks.isEmpty) chunks.add(cleanedTurkish);
    return chunks;
  }

  static void _appendParagraph(
    String para,
    List<String> chunks,
    StringBuffer buffer,
    int firstLeafCapacity,
    int safeMaxChars,
  ) {
    final cap = chunks.isEmpty ? firstLeafCapacity : safeMaxChars;
    final candidateLen =
        buffer.isEmpty ? para.length : buffer.length + 2 + para.length;
    if (candidateLen <= cap) {
      if (buffer.isNotEmpty) buffer.write('\n\n');
      buffer.write(para);
      return;
    }

    for (final sentence in _splitIntoSentences(para)) {
      final s = sentence.trim();
      if (s.isEmpty) continue;
      final activeCap = chunks.isEmpty ? firstLeafCapacity : safeMaxChars;
      if (s.length > activeCap) {
        _appendLongSentence(s, chunks, buffer, firstLeafCapacity, safeMaxChars);
      } else {
        _appendSentence(s, activeCap, chunks, buffer);
      }
    }

    final endCap = chunks.isEmpty ? firstLeafCapacity : safeMaxChars;
    if (buffer.isNotEmpty && buffer.length >= (endCap * 0.82).round()) {
      _flushBuffer(chunks, buffer);
    } else if (buffer.isNotEmpty) {
      buffer.write('\n\n');
    }
  }

  static void _appendLongSentence(
    String sentence,
    List<String> chunks,
    StringBuffer buffer,
    int firstLeafCapacity,
    int safeMaxChars,
  ) {
    for (final word in sentence.split(RegExp(r'\s+'))) {
      final wCap = chunks.isEmpty ? firstLeafCapacity : safeMaxChars;
      final nextLen =
          buffer.isEmpty ? word.length : buffer.length + 1 + word.length;
      if (nextLen > wCap && buffer.isNotEmpty) _flushBuffer(chunks, buffer);
      if (buffer.isNotEmpty) buffer.write(' ');
      buffer.write(word);
    }
  }

  static void _appendSentence(
    String sentence,
    int activeCap,
    List<String> chunks,
    StringBuffer buffer,
  ) {
    final nextLen =
        buffer.isEmpty ? sentence.length : buffer.length + 1 + sentence.length;
    if (nextLen > activeCap && buffer.isNotEmpty) _flushBuffer(chunks, buffer);
    if (buffer.isNotEmpty) buffer.write(' ');
    buffer.write(sentence);
  }

  static void _flushBuffer(List<String> chunks, StringBuffer buffer) {
    final text = buffer.toString().trim();
    if (text.isNotEmpty) chunks.add(text);
    buffer.clear();
  }

  /// Konumsal (positional) çağrılar için yardımcı sarmalayıcı
  static List<RahleSpreadLeafData> split(
    String turkishText,
    String arabicText,
    int pageNumber,
    String headerTitle,
    String subtitle,
    String reference, {
    int maxCharsPerLeaf = 920,
  }) {
    return chunkPage(
      turkishText: turkishText,
      arabicText: arabicText,
      pageNumber: pageNumber,
      headerTitle: headerTitle,
      subtitle: subtitle,
      reference: reference,
      maxCharsPerLeaf: maxCharsPerLeaf,
    );
  }

  static List<String> _splitIntoSentences(String paragraph) {
    final matches = RegExp(r'[^.!?…]+[.!?…]*\s*').allMatches(paragraph);
    final result = <String>[];
    for (final m in matches) {
      final part = m.group(0)?.trim() ?? '';
      if (part.isNotEmpty) result.add(part);
    }
    return result.isEmpty ? <String>[paragraph] : result;
  }
}
