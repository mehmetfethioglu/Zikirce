import 'package:flutter/material.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../domain/hifz_recitation_matcher.dart';

/// Summary scorecard rendered after stopping Dijital Hoca recitation.
class HifzDigitalHocaResultCard extends StatelessWidget {
  final HifzRecitationReport report;
  final HifzReviewGrade selectedGrade;
  final ValueChanged<HifzReviewGrade> onSelectGrade;
  final VoidCallback onSaveFsrs;
  final VoidCallback onShareReport;
  final VoidCallback? onPlayUserRecording;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;

  const HifzDigitalHocaResultCard({
    super.key,
    required this.report,
    required this.selectedGrade,
    required this.onSelectGrade,
    required this.onSaveFsrs,
    required this.onShareReport,
    this.onPlayUserRecording,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final pct = report.accuracyPercent.round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.45), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('🎓', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Arz Değerlendirmesi • %$pct',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: primaryText),
                    ),
                    Text(report.feedbackMessage, style: TextStyle(fontSize: 11.5, color: secondaryText)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _StatChip(label: 'Doğru: ${report.matchedCount}', color: const Color(0xFF10B981)),
              _StatChip(label: 'Eksik/Hata: ${report.missedCount}', color: const Color(0xFFEF4444)),
              if (report.omittedCount > 0)
                _StatChip(label: 'Atlanan (−): ${report.omittedCount}', color: const Color(0xFFDC2626)),
              if (report.substitutedCount > 0)
                _StatChip(label: 'Değişen (↔): ${report.substitutedCount}', color: const Color(0xFFEA580C)),
              if (report.extraWords.isNotEmpty)
                _StatChip(label: 'Eklenen (+): ${report.extraWords.length}', color: const Color(0xFF7C3AED)),
              if (report.phonemeIssueCount > 0)
                _StatChip(label: 'Fonem/Tecvid Notu: ${report.phonemeIssueCount}', color: const Color(0xFFD97706)),
              if (report.mistakeAyahs.isNotEmpty)
                _StatChip(
                  label: 'Ayetler: ${report.mistakeAyahs.join(", ")}',
                  color: const Color(0xFFD97706),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'FSRS Derecelendirmesi (${report.suggestedGrade.label} önerildi):',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: secondaryText),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: HifzReviewGrade.values.map((grade) {
              return ChoiceChip(
                label: Text('${grade.emoji} ${grade.label}', style: const TextStyle(fontSize: 11.5)),
                selected: selectedGrade == grade,
                selectedColor: grade.color.withValues(alpha: 0.2),
                onSelected: (_) => onSelectGrade(grade),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            key: const Key('digital_hoca_save_fsrs_btn'),
            onPressed: onSaveFsrs,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.check_circle_outline_rounded, size: 19),
            label: const Text('FSRS & Hata Defterine Kaydet', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          if (onPlayUserRecording != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('digital_hoca_play_self_btn'),
              onPressed: onPlayUserRecording,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.hearing_rounded, size: 17),
              label: const Text('Kendi Sesini Dinle'),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onShareReport,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 17),
            label: const Text('Refik / Hoca\'ya Rapor Gönder'),
          ),
        ],
      ),
    );
  }
}

/// Manual Arabic text input bar when native microphone STT is unavailable or toggled.
class HifzDigitalHocaFallbackBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sttAvailable;
  final VoidCallback onEvaluateText;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;

  const HifzDigitalHocaFallbackBar({
    super.key,
    required this.controller,
    required this.sttAvailable,
    required this.onEvaluateText,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            sttAvailable
                ? 'İsterseniz okuduğunuz metni manuel de yapıştırıp kontrol edebilirsiniz:'
                : 'Bu cihazda yerleşik Arapça ses tanıma desteklenmiyor; metin yapıştırarak Dijital Hoca analizini kullanabilirsiniz:',
            style: TextStyle(fontSize: 11.5, color: secondaryText),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: primaryText, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Arapça tilavet metni...',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                key: const Key('digital_hoca_manual_eval_btn'),
                onPressed: onEvaluateText,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Değerlendir', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: color)),
    );
  }
}
