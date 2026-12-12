import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/taklit_tagsis_share_export_service.dart';
import '../../domain/taklit_tagsis_service.dart';
import 'taklit_tagsis_share_controls.dart';
import 'taklit_tagsis_share_visual_card.dart';

String formatTaklitTagsisShareCaption(TaklitTagsisBrandGroup brandGroup) {
  final statusText = brandGroup.hasHealthHazard
      ? '🚨 SAĞLIĞI TEHLİKEYE DÜŞÜREN GIDA'
      : '⚠️ TAKLİT VEYA TAĞŞİŞ HİLESİ';

  return '''
$statusText
🏛️ T.C. Tarım ve Orman Bakanlığı Resmi Kara Liste İkazı

Marka: ${brandGroup.brandName}
Firma: ${brandGroup.companyName}
Uygunsuzluk: ${brandGroup.primaryReasonSummary}
Hileli Ürün Sayısı: ${brandGroup.productCount} Adet

Gıdalarınızı tüketmeden önce kontrol edin!
#OrganicScore #TarımBakanlığı #GüvenilirGıda
'''
      .trim();
}

class TaklitTagsisShareDialog extends StatefulWidget {
  final TaklitTagsisBrandGroup brandGroup;
  final TaklitTagsisShareExporter? exporter;

  const TaklitTagsisShareDialog({
    super.key,
    required this.brandGroup,
    this.exporter,
  });

  /// Opens the visual share dialog modal.
  static Future<void> show(
    BuildContext context,
    TaklitTagsisBrandGroup brandGroup,
  ) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TaklitTagsisShareDialog(brandGroup: brandGroup),
    );
  }

  @override
  State<TaklitTagsisShareDialog> createState() =>
      _TaklitTagsisShareDialogState();
}

class _TaklitTagsisShareDialogState extends State<TaklitTagsisShareDialog> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isStoryFormat = false;
  bool _isExporting = false;

  TaklitTagsisShareExporter get _exporter =>
      widget.exporter ?? const TaklitTagsisShareExportService();

  Future<Uint8List?> _captureCardBytes() async {
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Capture error: $e');
      return null;
    }
  }

  Future<void> _shareImage() async {
    setState(() => _isExporting = true);
    final bytes = await _captureCardBytes();
    if (bytes == null) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Görsel oluşturulamadı, lütfen tekrar deneyin.'),
        ),
      );
      return;
    }

    try {
      await _exporter.sharePng(
        bytes: bytes,
        brandName: widget.brandGroup.brandName,
        caption: formatTaklitTagsisShareCaption(widget.brandGroup),
      );
      if (!mounted) return;
      setState(() => _isExporting = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paylaşım hatası: $e')),
      );
    }
  }

  Future<void> _saveImage() async {
    setState(() => _isExporting = true);
    final bytes = await _captureCardBytes();
    if (bytes == null) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      return;
    }

    try {
      final result = await _exporter.savePng(
        bytes: bytes,
        brandName: widget.brandGroup.brandName,
      );
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Görsel cihaza kaydedildi: ${result.locationLabel}'),
          backgroundColor: AppColors.primaryEmerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydetme hatası: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    final borderColor = context.cardBorderColor;
    final brandGroup = widget.brandGroup;
    final isHazard = brandGroup.hasHealthHazard;
    final badgeColor = isHazard ? AppColors.dangerRed : AppColors.cautionGold;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.94,
      ),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          TaklitTagsisShareHeader(
            badgeColor: badgeColor,
            onClose: () => Navigator.pop(context),
          ),
          TaklitTagsisShareFormatToggle(
            isStoryFormat: _isStoryFormat,
            badgeColor: badgeColor,
            onFormatChanged: (isStory) =>
                setState(() => _isStoryFormat = isStory),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RepaintBoundary(
                    key: _cardKey,
                    child: TaklitTagsisShareVisualCard(
                      brandGroup: brandGroup,
                      isStoryFormat: _isStoryFormat,
                      badgeColor: badgeColor,
                      isHazard: isHazard,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TaklitTagsisShareActions(
            badgeColor: badgeColor,
            isExporting: _isExporting,
            onSave: _saveImage,
            onShare: _shareImage,
          ),
        ],
      ),
    );
  }
}
