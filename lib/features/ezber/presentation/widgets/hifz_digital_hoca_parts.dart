import 'package:flutter/material.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../domain/hifz_recitation_matcher.dart';

/// Displays RTL Mushaf words grouped by ayah, revealing or highlighting live STT progress.
class HifzDigitalHocaWordFlow extends StatelessWidget {
  final List<QuranAyatModel> verses;
  final HifzRecitationReport report;
  final bool hideUnreadWords;
  final Set<int> peekedIndices;
  final ValueChanged<int> onPeekWord;
  final void Function(int surahId, int ayahId) onPlayAyahAudio;
  final bool isDark;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;

  const HifzDigitalHocaWordFlow({
    super.key,
    required this.verses,
    required this.report,
    required this.hideUnreadWords,
    required this.peekedIndices,
    required this.onPeekWord,
    required this.onPlayAyahAudio,
    required this.isDark,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
  });

  @override
  Widget build(BuildContext context) {
    final wordsByAyah = <int, List<HifzEvaluatedWord>>{};
    for (final w in report.words) {
      wordsByAyah.putIfAbsent(w.ayahNumber, () => []).add(w);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: verses.map((verse) {
        final ayahWords = wordsByAyah[verse.ayetId] ?? const [];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderStroke),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Ayet ${verse.ayetId}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.volume_up_rounded, size: 19, color: Color(0xFF0D9488)),
                    tooltip: 'Hafızdan Ayeti Dinle',
                    onPressed: () => onPlayAyahAudio(verse.sureId, verse.ayetId),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 8,
                  alignment: WrapAlignment.start,
                  children: ayahWords.map((word) {
                    final isPeeked = peekedIndices.contains(word.globalIndex);
                    final isMasked =
                        hideUnreadWords && word.status == HifzWordEvalStatus.pending && !isPeeked;

                    final Color chipBg;
                    final Color textColor;
                    final Color? chipBorder;
                    switch (word.status) {
                      case HifzWordEvalStatus.matched:
                        chipBg = const Color(0xFF10B981).withValues(alpha: 0.16);
                        textColor = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);
                        chipBorder = const Color(0xFF10B981).withValues(alpha: 0.45);
                      case HifzWordEvalStatus.missed:
                        chipBg = const Color(0xFFEF4444).withValues(alpha: 0.14);
                        textColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
                        chipBorder = const Color(0xFFEF4444).withValues(alpha: 0.45);
                      case HifzWordEvalStatus.pending:
                        chipBg = isMasked
                            ? (isDark ? const Color(0xFF23302B) : const Color(0xFFE9F1ED))
                            : Colors.transparent;
                        textColor = isPeeked ? const Color(0xFFD97706) : primaryText;
                        chipBorder = isMasked ? borderStroke : null;
                    }

                    return InkWell(
                      onTap: isMasked ? () => onPeekWord(word.globalIndex) : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: BorderRadius.circular(8),
                          border: chipBorder != null ? Border.all(color: chipBorder) : null,
                        ),
                        child: Text(
                          isMasked ? '••••' : word.originalWord,
                          style: TextStyle(
                            fontFamily: 'mushaf',
                            fontSize: 21,
                            height: 1.55,
                            color: textColor,
                            decoration: word.status == HifzWordEvalStatus.missed
                                ? TextDecoration.underline
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Top mode switch (`Ezberden Arz` / `Yüzüne`) + live accuracy chip.
class HifzDigitalHocaModeBar extends StatelessWidget {
  final bool hideUnreadWords;
  final int accuracyPercent;
  final ValueChanged<bool> onModeChanged;

  const HifzDigitalHocaModeBar({
    super.key,
    required this.hideUnreadWords,
    required this.accuracyPercent,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('🙈 Ezberden Arz', style: TextStyle(fontSize: 11.5))),
              ButtonSegment(value: false, label: Text('👁️ Yüzüne', style: TextStyle(fontSize: 11.5))),
            ],
            selected: {hideUnreadWords},
            onSelectionChanged: (s) => onModeChanged(s.first),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF059669).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '%$accuracyPercent',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF059669)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom mic + finish bar for [HifzDigitalHocaScreen].
class HifzDigitalHocaBottomBar extends StatelessWidget {
  final bool isListening;
  final VoidCallback onToggleMic;
  final VoidCallback onFinishEvaluation;
  final Color cardBg;
  final Color borderStroke;

  const HifzDigitalHocaBottomBar({
    super.key,
    required this.isListening,
    required this.onToggleMic,
    required this.onFinishEvaluation,
    required this.cardBg,
    required this.borderStroke,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: cardBg,
          border: Border(top: BorderSide(color: borderStroke)),
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                key: const Key('digital_hoca_mic_btn'),
                onPressed: onToggleMic,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isListening ? const Color(0xFFEF4444) : const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: Icon(isListening ? Icons.stop_rounded : Icons.mic_rounded),
                label: Text(
                  isListening ? 'Dinlemeyi Durdur' : 'Tilaveti Başlat (AR)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              key: const Key('digital_hoca_finish_btn'),
              onPressed: onFinishEvaluation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.fact_check_outlined, size: 19),
              label: const Text('Arzı Bitir', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
