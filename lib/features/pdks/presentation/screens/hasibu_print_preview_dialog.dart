import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/services/hasibu_print_service.dart';
import '../providers/pdks_providers.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';

/// Personel kartları, listeler ve raporlar için ortak yazdırma önizleme ve çıktı tam sayfası.
Future<void> showHasibuPrintPreviewDialog(
  BuildContext context,
  WidgetRef ref, {
  required PrintableDocument document,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => _HasibuPrintPreviewPage(document: document),
    ),
  );
}

class _HasibuPrintPreviewPage extends ConsumerStatefulWidget {
  final PrintableDocument document;

  const _HasibuPrintPreviewPage({required this.document});

  @override
  ConsumerState<_HasibuPrintPreviewPage> createState() =>
      _HasibuPrintPreviewPageState();
}

class _HasibuPrintPreviewPageState
    extends ConsumerState<_HasibuPrintPreviewPage> {
  late final ScrollController _scrollController;
  bool _isBusy = false;
  PrintDispatchResult? _lastResult;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handlePrint() async {
    setState(() => _isBusy = true);
    final res = await ref
        .read(hasibuPrintGatewayProvider)
        .printDocument(widget.document);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _lastResult = res;
    });
  }

  Future<void> _handleSaveFile() async {
    setState(() => _isBusy = true);
    final res = await ref
        .read(hasibuPrintGatewayProvider)
        .savePrintableFile(widget.document);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _lastResult = res;
    });
  }

  Future<void> _handleCopyText() async {
    await Clipboard.setData(
      ClipboardData(text: widget.document.plainTextSummary),
    );
    if (!mounted) return;
    setState(() {
      _lastResult = const PrintDispatchResult(
        success: true,
        message: 'Yazdırılabilir metin özeti panoya kopyalandı.',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final doc = widget.document;

    return HasibuFullPageScaffold(
      maxWidth: 860,
      useCloseIcon: true,
      guideTopicId: HasibuGuideTopicId.attendanceReport,
      title: Row(
        children: [
          Icon(Icons.print_rounded, color: pal.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  doc.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                Text(
                  doc.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: pal.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: pal.accentSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                doc.landscape ? 'A4 Yatay' : 'A4 Dikey',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: pal.accent,
                ),
              ),
            ),
          ),
        ),
      ],
      bottomBar: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kapat'),
          ),
          OutlinedButton.icon(
            key: const ValueKey('print_dialog_copy_text_button'),
            onPressed: _isBusy ? null : _handleCopyText,
            icon: const Icon(Icons.copy_all_rounded, size: 16),
            label: const Text('Metni Kopyala'),
          ),
          OutlinedButton.icon(
            key: const ValueKey('print_dialog_save_html_button'),
            onPressed: _isBusy ? null : _handleSaveFile,
            icon: const Icon(Icons.save_alt_rounded, size: 16),
            label: const Text('Belgeyi Kaydet'),
          ),
          FilledButton.icon(
            key: const ValueKey('print_dialog_execute_button'),
            onPressed: _isBusy ? null : _handlePrint,
            icon: const Icon(Icons.print_rounded, size: 16),
            label: Text(_isBusy ? 'Hazırlanıyor...' : 'Yazdır'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'A4 yazıcı çıktısı veya PDF olarak kaydetmek için "Yazdır" düğmesini kullanabilirsiniz.',
              style: TextStyle(fontSize: 12.5, color: pal.textSecondary),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pal.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: SelectableText(
                      doc.plainTextSummary,
                      style: TextStyle(
                        fontFamily: 'Consolas',
                        fontSize: 12,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_lastResult != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: (_lastResult!.success
                          ? const Color(0xFF059669)
                          : const Color(0xFFDC2626))
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (_lastResult!.success
                            ? const Color(0xFF059669)
                            : const Color(0xFFDC2626))
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _lastResult!.message,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _lastResult!.success
                        ? const Color(0xFF059669)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
