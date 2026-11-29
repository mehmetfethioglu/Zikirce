import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../engine/ocr_proofreader_engine.dart';
import '../providers/reader_provider.dart';

/// "Tashih Sözlüğü" tab for managing custom auto-correct rules and ignored words.
class OcrCustomDictionaryTabView extends ConsumerStatefulWidget {
  const OcrCustomDictionaryTabView({super.key});

  @override
  ConsumerState<OcrCustomDictionaryTabView> createState() =>
      _OcrCustomDictionaryTabViewState();
}

class _OcrCustomDictionaryTabViewState
    extends ConsumerState<OcrCustomDictionaryTabView> {
  late final TextEditingController _wrongWordController;
  late final TextEditingController _correctWordController;

  @override
  void initState() {
    super.initState();
    _wrongWordController = TextEditingController();
    _correctWordController = TextEditingController();
  }

  @override
  void dispose() {
    _wrongWordController.dispose();
    _correctWordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(readerProvider.select((s) => s.currentReflowData));
    final entries = OcrProofreaderEngine.userAutoCorrectRules.entries.toList();
    final ignoredList = OcrProofreaderEngine.ignoredWords.toList()..sort();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        _AddRuleFormSection(
          wrongController: _wrongWordController,
          correctController: _correctWordController,
          onSave: _saveRule,
        ),
        const Divider(height: 24),
        _SavedRulesListSection(
          entries: entries,
          onDeleteRule: (key) async {
            await ref.read(readerProvider.notifier).removeCustomAutoCorrectRule(key);
            if (mounted) setState(() {});
          },
        ),
        const Divider(height: 24),
        _IgnoredWordsSection(
          ignoredList: ignoredList,
          onUnignore: (word) async {
            await ref.read(readerProvider.notifier).unignoreOcrWord(word);
            if (mounted) setState(() {});
          },
        ),
      ],
    );
  }

  Future<void> _saveRule() async {
    final wrong = _wrongWordController.text.trim();
    final right = _correctWordController.text.trim();
    if (wrong.isEmpty || right.isEmpty) return;

    await ref.read(readerProvider.notifier).addCustomAutoCorrectRule(wrong, right);
    _wrongWordController.clear();
    _correctWordController.clear();
    if (mounted) setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✨ "$wrong ➔ $right" otomatik düzeltme kuralı kaydedildi ve sayfaya uygulandı.',
          ),
        ),
      );
    }
  }
}

class _AddRuleFormSection extends StatelessWidget {
  final TextEditingController wrongController;
  final TextEditingController correctController;
  final VoidCallback onSave;

  const _AddRuleFormSection({
    required this.wrongController,
    required this.correctController,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Word "Otomatik Düzeltme" Kuralı Ekle',
          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Eklediğiniz kelimeler hem bu sayfada hem de bundan sonra taranacak tüm OCR sayfalarında otomatik olarak düzeltilir.',
          style: GoogleFonts.inter(
            fontSize: 11.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: wrongController,
                decoration: InputDecoration(
                  labelText: 'Hatalı Kelime',
                  hintText: 'Örn: deviet',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.arrow_forward_rounded, size: 18),
            ),
            Expanded(
              child: TextField(
                controller: correctController,
                decoration: InputDecoration(
                  labelText: 'Doğru Kelime',
                  hintText: 'Örn: devlet',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.save_outlined, size: 17),
          label: const Text('Kuralı Kaydet ve Sayfaya Uygula'),
          onPressed: onSave,
        ),
      ],
    );
  }
}

class _SavedRulesListSection extends StatelessWidget {
  final List<MapEntry<String, String>> entries;
  final ValueChanged<String> onDeleteRule;

  const _SavedRulesListSection({
    required this.entries,
    required this.onDeleteRule,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kayıtlı Otomatik Düzeltme Kuralları (${entries.length})',
          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Henüz özel bir otomatik düzeltme kuralı eklenmedi.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          )
        else
          for (int idx = 0; idx < entries.length; idx++) ...[
            if (idx > 0) const Divider(height: 1),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Row(
                children: [
                  Text(
                    entries[idx].key,
                    style: GoogleFonts.literata(
                      color: Colors.redAccent,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded, size: 14),
                  ),
                  Text(
                    entries[idx].value,
                    style: GoogleFonts.literata(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => onDeleteRule(entries[idx].key),
              ),
            ),
          ],
      ],
    );
  }
}

class _IgnoredWordsSection extends StatelessWidget {
  final List<String> ignoredList;
  final ValueChanged<String> onUnignore;

  const _IgnoredWordsSection({
    required this.ignoredList,
    required this.onUnignore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Yoksayılan / Özel Sözlük Kelimeleri (${ignoredList.length})',
          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (ignoredList.isEmpty)
          Text(
            'Öneriler sekmesinden yoksayılan veya özel sözlüğe eklenen kelime bulunmuyor.',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ignoredList
                .map((word) => InputChip(
                      label: Text(word, style: GoogleFonts.literata(fontSize: 12.5)),
                      deleteIcon: const Icon(Icons.close_rounded, size: 16),
                      onDeleted: () => onUnignore(word),
                    ))
                .toList(),
          ),
      ],
    );
  }
}
