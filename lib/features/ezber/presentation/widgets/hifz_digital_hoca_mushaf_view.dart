import 'package:flutter/material.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../domain/hifz_recitation_models.dart';

/// Continuous RTL Mushaf-paper view for live Dijital Hoca recitation (`Oku` / `Yüzüne`).
/// Unread words stay masked in place; spoken/missed/warning words reveal directly in context.
class HifzDigitalHocaMushafView extends StatelessWidget {
  final int pageNumber;
  final List<QuranAyatModel> verses;
  final HifzRecitationReport report;
  final bool hideUnreadWords;
  final Set<int> peekedIndices;
  final ValueChanged<int> onPeekWord;
  final void Function(int surahId, int ayahId, int wordOrder) onPlayWordOrAyah;
  final bool isDark;

  const HifzDigitalHocaMushafView({
    super.key,
    required this.pageNumber,
    required this.verses,
    required this.report,
    required this.hideUnreadWords,
    required this.peekedIndices,
    required this.onPeekWord,
    required this.onPlayWordOrAyah,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final paperBg = isDark ? const Color(0xFF1A221E) : const Color(0xFFFBF6EA);
    final paperBorder = isDark ? const Color(0xFF2F3E37) : const Color(0xFFE5D8BC);
    final inkColor = isDark ? const Color(0xFFEAECE8) : const Color(0xFF1F2421);

    final wordsByAyah = <int, List<HifzEvaluatedWord>>{};
    for (final w in report.words) {
      wordsByAyah.putIfAbsent(w.ayahNumber, () => <HifzEvaluatedWord>[]).add(w);
    }

    final flowChildren = <Widget>[];
    for (final verse in verses) {
      final ayahWords = wordsByAyah[verse.ayetId] ?? const <HifzEvaluatedWord>[];
      for (var i = 0; i < ayahWords.length; i++) {
        final word = ayahWords[i];
        final wordOrder = i + 1;
        final isPeeked = peekedIndices.contains(word.globalIndex);
        final isMasked =
            hideUnreadWords && word.status == HifzWordEvalStatus.pending && !isPeeked;

        flowChildren.add(
          _MushafWordToken(
            word: word,
            isMasked: isMasked,
            isPeeked: isPeeked,
            isDark: isDark,
            inkColor: inkColor,
            onTap: () {
              if (isMasked) {
                onPeekWord(word.globalIndex);
                return;
              }
              if (word.status != HifzWordEvalStatus.pending || word.hasPhonemeIssues) {
                _WordDiagnosticSheet.show(
                  context,
                  word: word,
                  onPlayWordOrAyah: () => onPlayWordOrAyah(verse.sureId, verse.ayetId, wordOrder),
                );
              }
            },
          ),
        );
      }
      flowChildren.add(
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF059669).withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: Text(
            _toArabicDigits(verse.ayetId),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF059669),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        color: paperBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: paperBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Sayfa $pageNumber • Mushaf Görünümü',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFA0B4AA) : const Color(0xFF7B6B4D),
                ),
              ),
              const Spacer(),
              Text(
                hideUnreadWords ? 'Kelimeye dokun: göz at' : 'Kelimeye dokun: analiz',
                style: TextStyle(
                  fontSize: 10.5,
                  color: isDark ? const Color(0xFF889D93) : const Color(0xFF8F7D5D),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              alignment: WrapAlignment.start,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 5,
              runSpacing: 9,
              children: flowChildren,
            ),
          ),
        ],
      ),
    );
  }

  static String _toArabicDigits(int number) {
    const digits = '٠١٢٣٤٥٦٧٨٩';
    return number
        .toString()
        .split('')
        .map((ch) => digits[int.parse(ch)])
        .join();
  }
}

class _MushafWordToken extends StatelessWidget {
  final HifzEvaluatedWord word;
  final bool isMasked;
  final bool isPeeked;
  final bool isDark;
  final Color inkColor;
  final VoidCallback onTap;

  const _MushafWordToken({
    required this.word,
    required this.isMasked,
    required this.isPeeked,
    required this.isDark,
    required this.inkColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasWarning = word.hasPhonemeIssues;
    Color bg = Colors.transparent;
    Color fg = inkColor;
    Color? underlineColor;

    switch (word.status) {
      case HifzWordEvalStatus.matched:
        if (hasWarning) {
          bg = const Color(0xFFF59E0B).withValues(alpha: 0.16);
          fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
          underlineColor = const Color(0xFFD97706);
        } else {
          bg = const Color(0xFF10B981).withValues(alpha: 0.14);
          fg = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);
        }
      case HifzWordEvalStatus.missed:
        bg = const Color(0xFFEF4444).withValues(alpha: 0.16);
        fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
        underlineColor = const Color(0xFFEF4444);
      case HifzWordEvalStatus.pending:
        if (isMasked) {
          bg = isDark ? const Color(0xFF28342E) : const Color(0xFFEDE4CE);
          fg = Colors.transparent;
        } else if (isPeeked) {
          bg = const Color(0xFFD97706).withValues(alpha: 0.14);
          fg = const Color(0xFFD97706);
        }
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: underlineColor != null
              ? Border(bottom: BorderSide(color: underlineColor, width: 2))
              : null,
        ),
        child: Text(
          isMasked ? '••••' : word.originalWord,
          style: TextStyle(
            fontFamily: 'mushaf',
            fontSize: 22,
            height: 1.55,
            color: isMasked ? (isDark ? const Color(0xFF53665C) : const Color(0xFFC0B18F)) : fg,
          ),
        ),
      ),
    );
  }
}

class _WordDiagnosticSheet extends StatelessWidget {
  final HifzEvaluatedWord word;
  final VoidCallback onPlayWordOrAyah;

  const _WordDiagnosticSheet({
    required this.word,
    required this.onPlayWordOrAyah,
  });

  static Future<void> show(
    BuildContext context, {
    required HifzEvaluatedWord word,
    required VoidCallback onPlayWordOrAyah,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (_) => _WordDiagnosticSheet(
        word: word,
        onPlayWordOrAyah: onPlayWordOrAyah,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kindLabel = switch (word.errorKind) {
      HifzWordErrorKind.omitted => 'Atlandı (−)',
      HifzWordErrorKind.substituted => 'Değişti (↔)',
      HifzWordErrorKind.none => word.hasPhonemeIssues ? 'Tecvid / Hareke Notu' : 'Doğru Eşleşti',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ayet ${word.ayahNumber} • $kindLabel',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF059669).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Beklenen Kelime', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ),
                Text(
                  word.originalWord,
                  style: const TextStyle(fontFamily: 'mushaf', fontSize: 28),
                ),
                if (word.heardWord != null && word.heardWord!.isNotEmpty) ...[
                  const Divider(height: 14),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Duyulan / Fonem', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ),
                  Text(
                    word.heardWord!,
                    style: const TextStyle(fontSize: 19, color: Color(0xFFB91C1C)),
                  ),
                ],
              ],
            ),
          ),
          if (word.phonemeIssues.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final issue in word.phonemeIssues)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.graphic_eq_rounded, color: Color(0xFFD97706)),
                title: Text(issue.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Text(issue.detail, style: const TextStyle(fontSize: 12)),
              ),
          ],
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              onPlayWordOrAyah();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D9488),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('Hafızdan Dinle'),
          ),
        ],
      ),
    );
  }
}
