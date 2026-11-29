import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Rect;

import '../../../data/datasources/database_helper.dart';
import '../domain/content_block.dart';
import '../domain/reading_mode_hysteresis.dart';
import '../engine/ocr_proofreader_engine.dart';
import '../engine/ocr_text_healer.dart';
import 'native_document_restorer.dart';
import 'optical_mask_cache_service.dart';

/// Taranmış PDF OCR Sonuç DTO'su (metin blokları, kelime kutuları, güven skoru ve optik alfa maskesi)
@immutable
class ScannedPageOcrResult {
  final List<ContentBlock> blocks;
  final String rawText;
  final bool hasNonLatinOrVisualWarning;
  final bool isFromCache;
  final OcrPageReviewReport ocrReviewReport;
  final double ocrConfidence;
  final List<OcrWordBox> wordBoxes;
  final String? opticalAlphaMaskPath;
  final List<OpticalWordBlob> opticalWordBlobs;
  final int opticalImageWidth;
  final int opticalImageHeight;
  final double detectedSkewDeg;
  final String ocrEngine;

  const ScannedPageOcrResult({
    required this.blocks,
    required this.rawText,
    this.hasNonLatinOrVisualWarning = false,
    this.isFromCache = false,
    this.ocrReviewReport = const OcrPageReviewReport.empty(),
    this.ocrConfidence = 1.0,
    this.wordBoxes = const [],
    this.opticalAlphaMaskPath,
    this.opticalWordBlobs = const [],
    this.opticalImageWidth = 0,
    this.opticalImageHeight = 0,
    this.detectedSkewDeg = 0.0,
    this.ocrEngine = 'legacy',
  });

  const ScannedPageOcrResult.empty()
      : blocks = const [],
        rawText = '',
        hasNonLatinOrVisualWarning = false,
        isFromCache = false,
        ocrReviewReport = const OcrPageReviewReport.empty(),
        ocrConfidence = 1.0,
        wordBoxes = const [],
        opticalAlphaMaskPath = null,
        opticalWordBlobs = const [],
        opticalImageWidth = 0,
        opticalImageHeight = 0,
        detectedSkewDeg = 0.0,
        ocrEngine = 'legacy';
}

/// SQLite + Disk LRU önbellek okuma/yazma ve ContentBlock JSON serileştirme deposu.
class ScannedOcrCacheRepository {
  final DatabaseHelper? dbHelper;
  final OpticalMaskCacheService opticalCache;

  const ScannedOcrCacheRepository({
    this.dbHelper,
    this.opticalCache = const OpticalMaskCacheService(),
  });

  DatabaseHelper get _db => dbHelper ?? DatabaseHelper.instance;

  static final RegExp _runningHeaderRegex = RegExp(
    r'^(?:\d{1,4}\s+[A-ZÇĞİÖŞÜÂÎÛ\s\-’\x27]{3,}|[A-ZÇĞİÖŞÜÂÎÛ\s\-’\x27]{3,}\s+\d{1,4})$',
  );
  static final RegExp _chapterTitleRegex = RegExp(
    r'^(?:BÖLÜM|Bölüm|FASIL|Fasıl|BAB|Bab|KISIM|Kısım|CİLT|Cilt|MADDE|Madde)\s+\d+',
  );
  static final RegExp _headingPhraseRegex = RegExp(
    r'^[A-ZÇĞİÖŞÜ][\p{L}\s,\-’\x27]+(?:Önemi|Hakkında|Gereği|Bölümü|Adabı|Edebleri|Kuralları|Durumu)$',
    unicode: true,
  );

  /// SQLite önbelleğinde bu sayfa için kaydedilmiş OCR sonucu varsa döndürür.
  Future<ScannedPageOcrResult?> tryGetCachedOrCorrectedPage({
    required String filePath,
    required int pageIndex,
    required bool isPaddleReady,
  }) async {
    if (filePath.isEmpty || filePath.startsWith('sample://')) return null;
    await OcrProofreaderEngine.ensureInitialized();
    try {
      final cachedRow = await _db.getScannedOcrPage(filePath, pageIndex);
      if (cachedRow == null) return null;

      final storedRaw = cachedRow['raw_text'] as String? ?? '';
      final jsonStr = cachedRow['structured_json'] as String? ?? '[]';
      final hasNonLatin = (cachedRow['has_non_latin'] as int? ?? 0) == 1;
      final wordBoxesJson = cachedRow['word_boxes_json'] as String? ?? '[]';
      final storedConfidence =
          (cachedRow['ocr_confidence'] as num?)?.toDouble() ?? 1.0;
      final cachedEngine = cachedRow['ocr_engine'] as String? ?? 'legacy';

      if (!kIsWeb &&
          Platform.isAndroid &&
          !cachedEngine.startsWith('paddle_onnx_v5') &&
          isPaddleReady) {
        return null;
      }

      final cachedBlocks = deserializeBlocks(jsonStr);
      if (cachedBlocks.isEmpty) return null;

      final proofread = OcrProofreaderEngine.proofreadBlocks(
        cachedBlocks,
        unhealedRawText: storedRaw,
      );
      final updatedJsonStr = serializeBlocks(proofread.blocks);
      if (proofread.didModifyBlocks || updatedJsonStr != jsonStr) {
        await _db.saveScannedOcrPage(
          filePath: filePath,
          pageIndex: pageIndex,
          rawText: storedRaw,
          structuredJson: updatedJsonStr,
          hasNonLatin: hasNonLatin,
          wordBoxesJson: wordBoxesJson,
          ocrConfidence: storedConfidence,
          ocrEngine: cachedEngine,
        );
      }

      final wordBoxes = deserializeWordBoxes(wordBoxesJson);
      final opticalMask = await opticalCache.getMask(
        filePath: filePath,
        pageIndex: pageIndex,
      );
      final finalRawText = proofread.blocks
          .whereType<TextBlock>()
          .map((b) => b.text)
          .join('\n\n');

      return ScannedPageOcrResult(
        blocks: proofread.blocks,
        rawText: finalRawText.isNotEmpty ? finalRawText : OcrTextHealer.heal(storedRaw),
        hasNonLatinOrVisualWarning: hasNonLatin,
        isFromCache: true,
        ocrReviewReport: proofread.report,
        ocrConfidence: storedConfidence,
        wordBoxes: wordBoxes,
        opticalAlphaMaskPath: opticalMask?.maskImagePath,
        opticalWordBlobs: opticalMask?.wordBlobs ?? const [],
        opticalImageWidth: opticalMask?.imageWidth ?? 0,
        opticalImageHeight: opticalMask?.imageHeight ?? 0,
        detectedSkewDeg: opticalMask?.detectedSkewDeg ?? 0.0,
        ocrEngine: cachedEngine,
      );
    } catch (e) {
      debugPrint('ScannedOcrCacheRepository tryGetCachedOrCorrectedPage notice: $e');
      return null;
    }
  }

  /// Yeni OCR çıktısını kalıcı SQLite önbelleğine yazar.
  Future<void> saveScannedPage({
    required String filePath, required int pageIndex, required String rawText,
    required List<ContentBlock> blocks, required bool hasNonLatin,
    required List<OcrWordBox> wordBoxes, required double ocrConfidence,
    required String recommendedMode, required String ocrEngine,
  }) async {
    try {
      await _db.saveScannedOcrPage(
        filePath: filePath, pageIndex: pageIndex, rawText: rawText,
        structuredJson: serializeBlocks(blocks), hasNonLatin: hasNonLatin,
        wordBoxesJson: jsonEncode(wordBoxes.map((w) => w.toJson()).toList()),
        ocrConfidence: ocrConfidence, recommendedMode: recommendedMode, ocrEngine: ocrEngine,
      );
    } catch (e) {
      debugPrint('ScannedOcrCacheRepository saveScannedPage notice: $e');
    }
  }

  /// Kullanıcının "Gözden Geçir" panelinden yaptığı kelime düzeltmelerini kaydeder.
  Future<void> persistCorrectedPageBlocks({
    required String filePath,
    required int pageIndex,
    required List<ContentBlock> blocks,
    bool hasNonLatin = false,
  }) async {
    if (filePath.isEmpty || filePath.startsWith('sample://')) return;
    try {
      final existing = await _db.getScannedOcrPage(filePath, pageIndex);
      final rawText = existing?['raw_text'] as String? ??
          blocks.whereType<TextBlock>().map((b) => b.text).join('\n\n');
      final wordBoxesJson = existing?['word_boxes_json'] as String? ?? '[]';
      final ocrConf = (existing?['ocr_confidence'] as num?)?.toDouble() ?? 1.0;
      final existingEngine = existing?['ocr_engine'] as String? ?? 'legacy';
      await _db.saveScannedOcrPage(
        filePath: filePath,
        pageIndex: pageIndex,
        rawText: rawText,
        structuredJson: serializeBlocks(blocks),
        hasNonLatin: hasNonLatin,
        wordBoxesJson: wordBoxesJson,
        ocrConfidence: ocrConf,
        ocrEngine: existingEngine,
      );
    } catch (e) {
      debugPrint('ScannedOcrCacheRepository persistCorrectedPageBlocks notice: $e');
    }
  }

  static List<OcrWordBox> deserializeWordBoxes(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(OcrWordBox.fromJson)
          .toList();
    } catch (e) {
      debugPrint('ScannedOcrCacheRepository deserializeWordBoxes notice: $e');
      return const [];
    }
  }

  static String serializeBlocks(List<ContentBlock> blocks) {
    final list = <Map<String, dynamic>>[];
    for (final b in blocks) {
      if (b is TextBlock) {
        list.add({
          'type': 'text',
          'text': b.text,
          'isHeading': b.isHeading,
          'isArabic': b.isArabic,
          'footnoteAnchors': b.footnoteAnchors
              .map((a) => {'key': a.key, 'indexInText': a.indexInText, 'content': a.content})
              .toList(),
        });
      } else if (b is OpticalInkBlock) {
        list.add({
          'type': 'optical_ink',
          'title': b.title,
          'alphaMaskPath': b.alphaMaskPath,
          'left': b.cropRect.left,
          'top': b.cropRect.top,
          'width': b.cropRect.width,
          'height': b.cropRect.height,
          'isArabic': b.isArabic,
          'fallbackText': b.fallbackText,
        });
      }
    }
    return jsonEncode(list);
  }

  static List<ContentBlock> deserializeBlocks(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr) as List<dynamic>;
      final blocks = <ContentBlock>[];
      for (int idx = 0; idx < decoded.length; idx++) {
        final map = decoded[idx] as Map<String, dynamic>;
        final type = map['type'] as String?;
        if (type == 'optical_ink') {
          final optical = _decodeOpticalBlock(map);
          if (optical != null) blocks.add(optical);
          continue;
        }
        if (type == 'text') {
          _appendDecodedTextBlock(map, idx, decoded.length, blocks);
        }
      }
      return blocks;
    } catch (e) {
      debugPrint('ScannedOcrCacheRepository deserializeBlocks notice: $e');
      return [];
    }
  }

  static OpticalInkBlock? _decodeOpticalBlock(Map<String, dynamic> map) {
    final maskPath = map['alphaMaskPath'] as String? ?? '';
    if (maskPath.isEmpty) return null;
    return OpticalInkBlock(
      title: map['title'] as String? ?? 'Orijinal Baskı Kesiti',
      alphaMaskPath: maskPath,
      cropRect: Rect.fromLTWH(
        (map['left'] as num?)?.toDouble() ?? 0.0,
        (map['top'] as num?)?.toDouble() ?? 0.0,
        (map['width'] as num?)?.toDouble() ?? 0.0,
        (map['height'] as num?)?.toDouble() ?? 0.0,
      ),
      isArabic: (map['isArabic'] as bool?) ?? false,
      fallbackText: map['fallbackText'] as String?,
    );
  }

  static void _appendDecodedTextBlock(
    Map<String, dynamic> map,
    int idx,
    int totalCount,
    List<ContentBlock> blocks,
  ) {
    final anchors = <FootnoteAnchor>[
      for (final a in (map['footnoteAnchors'] as List<dynamic>? ?? const []))
        FootnoteAnchor(
          key: (a as Map<String, dynamic>)['key'] as String? ?? '',
          indexInText: a['indexInText'] as int? ?? 0,
          content: a['content'] as String?,
        ),
    ];
    final healedFull = OcrTextHealer.heal(map['text'] as String? ?? '');
    if (healedFull.isEmpty) return;
    if ((idx == 0 || idx == totalCount - 1) &&
        healedFull.length < 75 &&
        !_chapterTitleRegex.hasMatch(healedFull) &&
        _runningHeaderRegex.hasMatch(healedFull)) {
      return;
    }

    for (final sub in healedFull.split(RegExp(r'\n\s*\n'))) {
      final healedText = OcrTextHealer.heal(sub.trim());
      if (healedText.isEmpty) continue;
      final wasArabic = map['isArabic'] as bool? ?? false;
      final validArabic = wasArabic && OcrTextHealer.isValidArabicSegment(healedText);
      final isHeading =
          ((map['isHeading'] as bool? ?? false) || _looksLikeHeading(healedText, validArabic)) &&
          !validArabic;

      if (_tryMergeWithPreviousBlock(blocks, healedText, isHeading, validArabic, anchors)) {
        continue;
      }
      blocks.add(
        TextBlock(
          text: healedText,
          isHeading: isHeading,
          isArabic: validArabic,
          footnoteAnchors: anchors,
        ),
      );
    }
  }

  static bool _looksLikeHeading(String text, bool validArabic) {
    if (validArabic || text.length >= 80) return false;
    if (text.endsWith('.') || text.endsWith('!') || text.endsWith('?')) return false;
    final allCaps = text.toUpperCase() == text &&
        text.length >= 3 &&
        RegExp(r'[\p{L}]', unicode: true).hasMatch(text);
    return allCaps || _headingPhraseRegex.hasMatch(text);
  }

  static bool _tryMergeWithPreviousBlock(
    List<ContentBlock> blocks,
    String healedText,
    bool isHeading,
    bool validArabic,
    List<FootnoteAnchor> anchors,
  ) {
    if (blocks.isEmpty || blocks.last is! TextBlock || isHeading || validArabic) {
      return false;
    }
    final prev = blocks.last as TextBlock;
    if (prev.isHeading || prev.isArabic) return false;
    final prevTrimmed = prev.text.trimRight();
    final prevEndsPunct = prevTrimmed.endsWith('.') ||
        prevTrimmed.endsWith('!') ||
        prevTrimmed.endsWith('?') ||
        prevTrimmed.endsWith(':') ||
        prevTrimmed.endsWith('”') ||
        prevTrimmed.endsWith('"');
    final startsLower = RegExp(r'^[a-zçğıöşüâîû]').hasMatch(healedText);
    final continues = startsLower ||
        RegExp(r'^Türk\s+Gençliğine', unicode: true).hasMatch(healedText);
    if (!startsLower && (prevEndsPunct || !continues)) return false;

    blocks[blocks.length - 1] = TextBlock(
      text: OcrTextHealer.heal('$prevTrimmed $healedText'),
      isHeading: false,
      isArabic: false,
      footnoteAnchors: [...prev.footnoteAnchors, ...anchors],
    );
    return true;
  }
}
