import 'package:flutter/material.dart';
import '../../domain/hifz_fsrs_models.dart';

/// Tek satırlık Ham / Pişmiş / Has ilerleme özeti + Cetvel kısayolu.
class HifzCompactProgressStrip extends StatelessWidget {
  final int hamCount;
  final int pismisCount;
  final int hasCount;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color accentColor;
  final VoidCallback onOpenCetvel;

  const HifzCompactProgressStrip({
    super.key,
    required this.hamCount,
    required this.pismisCount,
    required this.hasCount,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.accentColor,
    required this.onOpenCetvel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderStroke),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _MiniStageStat(label: '🔴 Ham', count: hamCount, textColor: primaryTextColor),
                _MiniStageStat(label: '🟡 Pişmiş', count: pismisCount, textColor: primaryTextColor),
                _MiniStageStat(label: '🟢 Has', count: hasCount, textColor: primaryTextColor),
              ],
            ),
          ),
          InkWell(
            onTap: onOpenCetvel,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Cetvel',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 17, color: accentColor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStageStat extends StatelessWidget {
  final String label;
  final int count;
  final Color textColor;

  const _MiniStageStat({
    required this.label,
    required this.count,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label $count',
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: textColor,
      ),
    );
  }
}

/// Ana odak kartı: Bugünün Vazifesi + Ezbere Başla + Tekrar Et + Sesli Dinlet.
class HifzTodayVazifeHeroCard extends StatelessWidget {
  final HifzDailyQueue queue;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final bool isDark;
  final ValueChanged<int> onStartWorkshop;
  final void Function(String modeKey, int pageId) onStartReview;
  final ValueChanged<int> onStartDigitalHoca;
  final VoidCallback onRebalanceOverdue;

  const HifzTodayVazifeHeroCard({
    super.key,
    required this.queue,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.isDark,
    required this.onStartWorkshop,
    required this.onStartReview,
    required this.onStartDigitalHoca,
    required this.onRebalanceOverdue,
  });

  @override
  Widget build(BuildContext context) {
    final dueReviewCount = queue.pismisPages.length + queue.hasDuePages.length;
    final statusPillBg = queue.isHamDoneToday
        ? const Color(0xFF10B981).withValues(alpha: 0.14)
        : accentColor.withValues(alpha: 0.12);
    final statusPillFg =
        queue.isHamDoneToday ? const Color(0xFF10B981) : accentColor;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bugünün Vazifesi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: primaryTextColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusPillBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  queue.isHamDoneToday
                      ? '✅ Tamam'
                      : '~${queue.estimatedMinutesToday} dk',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: statusPillFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Sayfa ${queue.hamPageId} · ${queue.hamSurahName} (${queue.hamJuzNo}. Cüz)',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: primaryTextColor,
            ),
          ),
          if (queue.hasRebalanceSuggestion) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: onRebalanceOverdue,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '⚠️ ${queue.overdueCount} tekrar birikti · Dengele',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD97706),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: () => onStartWorkshop(queue.hamPageId),
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: const Text(
                'Ezbere Başla',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryTextColor,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    side: BorderSide(color: borderStroke),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (queue.pismisPages.isNotEmpty) {
                      onStartReview('Bosluk', queue.pismisPages.first.plan.pageId);
                    } else if (queue.hasDuePages.isNotEmpty) {
                      onStartReview('Baglama', queue.hasDuePages.first.plan.pageId);
                    } else {
                      onStartReview('Bosluk', queue.hamPageId);
                    }
                  },
                  icon: Icon(Icons.replay_rounded, size: 17, color: accentColor),
                  label: Text(
                    'Tekrar Et ($dueReviewCount)',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryTextColor,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    side: BorderSide(color: borderStroke),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => onStartDigitalHoca(queue.hamPageId),
                  icon: Icon(Icons.mic_rounded, size: 17, color: accentColor),
                  label: const Text(
                    'Sesli Dinlet',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
