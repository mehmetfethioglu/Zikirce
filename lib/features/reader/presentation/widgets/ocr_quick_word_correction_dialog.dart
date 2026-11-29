import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../engine/ocr_proofreader_engine.dart';
import '../providers/reader_provider.dart';

/// Quick Word-style correction dialog for any selected or suspicious OCR word.
class OcrQuickWordCorrectionDialog extends StatefulWidget {
  final String initialWord;
  final WidgetRef ref;

  const OcrQuickWordCorrectionDialog({
    required this.initialWord,
    required this.ref,
    super.key,
  });

  static Future<void> show(
    BuildContext context,
    WidgetRef ref,
    String selectedText,
  ) async {
    final cleanWord = selectedText.trim().split(RegExp(r'\s+')).first;
    if (cleanWord.isEmpty) return;
    await showDialog(
      context: context,
      builder: (_) => OcrQuickWordCorrectionDialog(
        initialWord: cleanWord,
        ref: ref,
      ),
    );
  }

  @override
  State<OcrQuickWordCorrectionDialog> createState() =>
      _OcrQuickWordCorrectionDialogState();
}

class _OcrQuickWordCorrectionDialogState
    extends State<OcrQuickWordCorrectionDialog> {
  late final TextEditingController _controller;
  late final List<String> _suggestions;
  bool _alwaysAutoCorrect = true;

  @override
  void initState() {
    super.initState();
    _suggestions = OcrProofreaderEngine.suggestForWord(widget.initialWord);
    _controller = TextEditingController(
      text: _suggestions.isNotEmpty ? _suggestions.first : widget.initialWord,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      backgroundColor: theme.colorScheme.surface,
      title: Row(
        children: [
          Icon(Icons.spellcheck_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Kelime Tashihi: “${widget.initialWord}”',
              style: GoogleFonts.literata(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_suggestions.isNotEmpty) ...[
              Text('Önerilen Düzeltmeler:',
                  style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _suggestions
                    .map((s) => ActionChip(
                          label: Text(s,
                              style: GoogleFonts.inter(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                          onPressed: () => setState(() => _controller.text = s),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Düzeltilmiş Kelime',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _alwaysAutoCorrect,
              onChanged: (v) => setState(() => _alwaysAutoCorrect = v ?? true),
              title: Text(
                'Otomatik Düzeltme sözlüğüne ekle (sonraki OCR sayfalarında otomatik düzelt)',
                style: GoogleFonts.inter(fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton.icon(
          icon: const Icon(Icons.check_rounded, size: 17),
          label: const Text('Sayfada Düzelt'),
          onPressed: () => _applyAndClose(context),
        ),
      ],
    );
  }

  Future<void> _applyAndClose(BuildContext context) async {
    final target = _controller.text.trim();
    if (target.isNotEmpty && target != widget.initialWord) {
      await widget.ref.read(readerProvider.notifier).applyOcrWordCorrection(
            originalWord: widget.initialWord,
            correctedWord: target,
            addToAutoCorrectRules: _alwaysAutoCorrect,
          );
    }
    if (context.mounted) Navigator.pop(context);
  }
}
