import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/services/haptic_service.dart';
import '../../domain/hifz_curriculum_planner.dart';
import '../../domain/hifz_fsrs_models.dart';

/// Shareable hifz achievement certificate & optional teacher/companion audio sender.
class HifzProgressShareSheet extends StatelessWidget {
  final HifzDailyQueue queue;
  final String? latestRecordingPath;

  const HifzProgressShareSheet({
    super.key,
    required this.queue,
    this.latestRecordingPath,
  });

  static Future<void> show(
    BuildContext context, {
    required HifzDailyQueue queue,
    String? latestRecordingPath,
  }) {
    HapticService.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HifzProgressShareSheet(
        queue: queue,
        latestRecordingPath: latestRecordingPath,
      ),
    );
  }

  String _buildShareMessage() {
    final proj = HifzCurriculumPlanner.calculateProjection(
      config: queue.config,
      statusesByPage: queue.statusesByPage,
    );
    return '${queue.rank.emoji} Zikirce Hafızlık Rahlesi\n'
        'Unvan: ${queue.rank.title}\n'
        '🟢 Has: ${queue.hasCount} sayfa · 🟡 Pişmiş: ${queue.pismisCount} sayfa · 🔴 Ham: ${queue.hamCount} sayfa\n'
        '🧠 Hafıza Sağlığı: %${queue.memoryHealthPercent} · 🔥 Seri: ${queue.hafizlikStreakDays} gün\n'
        '📚 Müfredat (${queue.config.method.title}): ${proj.completedPages}/${proj.totalTargetPages} sayfa\n\n'
        '${queue.dailyQuote}';
  }

  Future<void> _shareProgressText() async {
    await Share.share(_buildShareMessage());
  }

  Future<void> _shareVoiceRecording() async {
    final path = latestRecordingPath;
    if (path == null || !File(path).existsSync()) return;
    await Share.shareXFiles(
      [XFile(path)],
      text:
          'Zikirce Tilavet / Arz Kaydım · Sayfa ${queue.hamPageId} (${queue.hamSurahName})',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A2420) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    const emerald = Color(0xFF10B981);
    const gold = Color(0xFFD97706);

    final projection = HifzCurriculumPlanner.calculateProjection(
      config: queue.config,
      statusesByPage: queue.statusesByPage,
    );
    final hasAudioFile =
        latestRecordingPath != null && File(latestRecordingPath!).existsSync();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              key: const Key('hifz_certificate_preview_card'),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF14352B), const Color(0xFF282012)]
                      : [const Color(0xFFECFDF5), const Color(0xFFFFFBEB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: gold.withValues(alpha: 0.55), width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(queue.rank.emoji, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'HAFIZLIK İLERLEME BERATI',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                                color: gold,
                              ),
                            ),
                            Text(
                              queue.rank.title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: emerald.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '%${queue.memoryHealthPercent} Sağlık',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: emerald,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _CertStat(label: 'Has', val: '${queue.hasCount}', color: emerald),
                      const SizedBox(width: 8),
                      _CertStat(label: 'Pişmiş', val: '${queue.pismisCount}', color: gold),
                      const SizedBox(width: 8),
                      _CertStat(label: 'Seri', val: '${queue.hafizlikStreakDays}g', color: const Color(0xFF0284C7)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: projection.completionRatio,
                      minHeight: 7,
                      color: emerald,
                      backgroundColor: Colors.grey.withValues(alpha: 0.2),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${queue.config.method.title}: ${projection.completedPages}/${projection.totalTargetPages} sayfa tamamlandı',
                    style: TextStyle(fontSize: 11, color: secondaryText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              key: const Key('hifz_share_text_btn'),
              onPressed: _shareProgressText,
              style: ElevatedButton.styleFrom(
                backgroundColor: emerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Tebrik & İlerleme Kartını Paylaş', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            if (hasAudioFile) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _shareVoiceRecording,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.mic_rounded, size: 18),
                label: const Text('Ses Kaydını Hocaya / Refike Gönder', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CertStat extends StatelessWidget {
  final String label;
  final String val;
  final Color color;

  const _CertStat({required this.label, required this.val, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(val, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: TextStyle(fontSize: 10.5, color: color)),
          ],
        ),
      ),
    );
  }
}
