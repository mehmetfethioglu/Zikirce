import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pdfx/pdfx.dart' as pdfx;

import '../domain/ocr_precision_profile.dart';

/// Rasterized PDF page image payload and coordinate scaling metadata.
@immutable
class RenderedPdfPage {
  final Uint8List pngBytes;
  final double pageWidth;
  final double pageHeight;
  final double renderWidth;
  final double renderHeight;
  final double scaleX;
  final double scaleY;

  const RenderedPdfPage({
    required this.pngBytes,
    required this.pageWidth,
    required this.pageHeight,
    required this.renderWidth,
    required this.renderHeight,
    required this.scaleX,
    required this.scaleY,
  });
}

/// Thread-safe, serialized `pdfx` rasterizer caching the open PDF handle across
/// consecutive page renders to prevent native PDFium contention.
class PdfPageRasterizer {
  static pdfx.PdfDocument? _cachedPdfDoc;
  static String? _cachedPdfPath;
  static Future<void> _pdfRenderQueue = Future<void>.value();

  const PdfPageRasterizer();

  static Future<T> withRenderLock<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _pdfRenderQueue = _pdfRenderQueue.whenComplete(() async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<RenderedPdfPage?> renderPage({
    required String filePath,
    required int pageIndex,
    double originalPageWidth = 0,
    double originalPageHeight = 0,
    bool fastPaddleRender = false,
    OcrPrecisionProfile? precisionProfile,
  }) {
    return withRenderLock(() async {
      for (int attempt = 0; attempt < 2; attempt++) {
        pdfx.PdfPage? page;
        try {
          final doc = await _ensureDocumentOpen(filePath);
          if (pageIndex < 0 || pageIndex >= doc.pagesCount) return null;
          page = await doc.getPage(pageIndex + 1);
          return await _renderOpenedPage(
            page: page,
            originalPageWidth: originalPageWidth,
            originalPageHeight: originalPageHeight,
            fastPaddleRender: fastPaddleRender,
            precisionProfile: precisionProfile,
          );
        } catch (e) {
          debugPrint('PdfPageRasterizer render error (attempt ${attempt + 1}): $e');
          await _resetCachedDocument();
          if (attempt == 1) return null;
        } finally {
          try {
            if (page != null) await page.close();
          } catch (e) {
            debugPrint('PdfPageRasterizer close warning: $e');
          }
        }
      }
      return null;
    });
  }

  static Future<void> dispose() => withRenderLock(_resetCachedDocument);

  static Future<pdfx.PdfDocument> _ensureDocumentOpen(String filePath) async {
    if (_cachedPdfDoc != null && _cachedPdfPath == filePath) {
      return _cachedPdfDoc!;
    }
    await _resetCachedDocument();
    _cachedPdfDoc = await pdfx.PdfDocument.openFile(filePath);
    _cachedPdfPath = filePath;
    return _cachedPdfDoc!;
  }

  static Future<void> _resetCachedDocument() async {
    try {
      await _cachedPdfDoc?.close();
    } catch (e) {
      debugPrint('PdfPageRasterizer cached doc close notice: $e');
    }
    _cachedPdfDoc = null;
    _cachedPdfPath = null;
  }

  Future<RenderedPdfPage?> _renderOpenedPage({
    required pdfx.PdfPage page,
    required double originalPageWidth,
    required double originalPageHeight,
    required bool fastPaddleRender,
    required OcrPrecisionProfile? precisionProfile,
  }) async {
    final pageWidth =
        originalPageWidth > 0 ? originalPageWidth : page.width.toDouble();
    final pageHeight =
        originalPageHeight > 0 ? originalPageHeight : page.height.toDouble();

    final targetDpiScale = precisionProfile != null
        ? (precisionProfile.renderDpi / 72.0)
        : (fastPaddleRender ? (220.0 / 72.0) : (300.0 / 72.0));
    final maxSide = precisionProfile?.maxRenderSide ??
        (fastPaddleRender ? 2048.0 : 3200.0);
    final useLosslessPng = precisionProfile?.useLosslessPng ?? !fastPaddleRender;

    final renderWidth =
        (page.width * targetDpiScale).roundToDouble().clamp(400.0, maxSide);
    final renderHeight =
        (page.height * targetDpiScale).roundToDouble().clamp(400.0, maxSide);
    final scaleX = page.width > 0 ? (renderWidth / page.width) : targetDpiScale;
    final scaleY =
        page.height > 0 ? (renderHeight / page.height) : targetDpiScale;

    final pageImage = await page.render(
      width: renderWidth,
      height: renderHeight,
      format: useLosslessPng
          ? pdfx.PdfPageImageFormat.png
          : pdfx.PdfPageImageFormat.jpeg,
      backgroundColor: '#FFFFFF',
      quality: useLosslessPng ? 100 : 95,
    );
    if (pageImage == null || pageImage.bytes.isEmpty) return null;

    return RenderedPdfPage(
      pngBytes: pageImage.bytes,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      renderWidth: renderWidth,
      renderHeight: renderHeight,
      scaleX: scaleX,
      scaleY: scaleY,
    );
  }
}
