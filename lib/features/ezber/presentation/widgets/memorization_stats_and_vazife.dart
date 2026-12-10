import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../domain/hifz_curriculum_planner.dart';
import '../../domain/hifz_fsrs_models.dart';

class MemorizationStatsPillsRow extends StatelessWidget {
  final int hamCount;
  final int pismisCount;
  final int hasCount;
  final bool isDark;

  const MemorizationStatsPillsRow({
    super.key,
    required this.hamCount,
    required this.pismisCount,
    required this.hasCount,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: MemorizationStatPill(label: '🔴 Ham', count: hamCount, color: const Color(0xFFD32F2F), bg: isDark ? const Color(0xFF422222) : const Color(0xFFFFEBEE))),
        const SizedBox(width: 8),
        Expanded(child: MemorizationStatPill(label: '🟡 Pişmiş', count: pismisCount, color: const Color(0xFFD97706), bg: isDark ? const Color(0xFF423E22) : const Color(0xFFFFFDE7))),
        const SizedBox(width: 8),
        Expanded(child: MemorizationStatPill(label: '🟢 Has', count: hasCount, color: const Color(0xFF2E7D32), bg: isDark ? const Color(0xFF224222) : const Color(0xFFE8F5E9))),
      ],
    );
  }
}

class MemorizationStatPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color bg;

  const MemorizationStatPill({
    super.key,
    required this.label,
    required this.count,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class MemorizationMuderrisBanner extends StatelessWidget {
  final HifzDailyQueue queue;
  final bool isDark;
  final Color borderStroke;
  final Color accentColor;
  final Color primaryTextColor;
  final VoidCallback? onOpenCurriculumWizard;

  const MemorizationMuderrisBanner({
    super.key,
    required this.queue,
    required this.isDark,
    required this.borderStroke,
    required this.accentColor,
    required this.primaryTextColor,
    this.onOpenCurriculumWizard,
  });

  @override
  Widget build(BuildContext context) {
    final streakLabel = queue.hafizlikStreakDays > 0
        ? '🔥 ${queue.hafizlikStreakDays} Gün'
        : '🧠 %${queue.memoryHealthPercent}';
    final projection = HifzCurriculumPlanner.calculateProjection(
      config: queue.config,
      statusesByPage: queue.statusesByPage,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF33291F) : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${queue.rank.emoji} Unvan: ${queue.rank.title}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: accentColor),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF241E18) : const Color(0xFFFFF8E7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$streakLabel · %${queue.memoryHealthPercent}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFB25E00)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            queue.dailyQuote,
            style: TextStyle(fontSize: 12.2, fontStyle: FontStyle.italic, color: primaryTextColor, height: 1.35),
          ),
          if (onOpenCurriculumWizard != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${queue.config.method.title} · ${HifzCurriculumPlanner.paceShortLabel(queue.config.dailyPacePages)}/gün (${projection.completedPages}/${projection.totalTargetPages})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accentColor),
                  ),
                ),
                TextButton.icon(
                  onPressed: onOpenCurriculumWizard,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                  ),
                  icon: Icon(Icons.tune_rounded, size: 15, color: accentColor),
                  label: Text(
                    queue.config.isConfigured ? 'Programı Düzenle' : 'Programı Kur',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accentColor),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class MemorizationDailyVazifeCard extends StatelessWidget {
  final HifzDailyQueue queue;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final void Function(String modeKey, int pageNumber) onStartMode;
  final ValueChanged<int>? onStartWorkshop;
  final VoidCallback? onRebalanceOverdue;

  const MemorizationDailyVazifeCard({
    super.key,
    required this.queue,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onStartMode,
    this.onStartWorkshop,
    this.onRebalanceOverdue,
  });

  @override
  Widget build(BuildContext context) {
    final pismisFirst = queue.pismisPages.isNotEmpty ? queue.pismisPages.first : null;
    final hasFirst = queue.hasDuePages.isNotEmpty ? queue.hasDuePages.first : null;

    final pismisSubtitle = pismisFirst != null
        ? 'Sayfa ${pismisFirst.plan.pageId} · ${SurahDataProvider.getSurahNameForPage(pismisFirst.plan.pageId)} (${queue.pismisPages.length} sayfa)'
        : 'Henüz pişmiş kuyruğu yok · Yeni ders ile başlar';

    final hasSubtitle = hasFirst != null
        ? 'Sayfa ${hasFirst.plan.pageId} (%${hasFirst.retrievabilityPercent} hafıza) · ${queue.hasDuePages.length} sayfa vakti geldi'
        : (queue.hasCount > 0
            ? 'Tüm Has sayfalar taze (%${queue.memoryHealthPercent})'
            : '5 gün pekişen sayfalar burada muhafaza edilir');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bugünün Rahlesi (~${queue.estimatedMinutesToday} dk)',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
              ),
              if (queue.isHamDoneToday)
                const Text(
                  '✅ Günlük Ham Tamam',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF10B981),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          MemorizationVazifeRow(
            iconEmoji: '🔴',
            title: '1. Yeni Ders (Ham)',
            subtitle: 'Sayfa ${queue.hamPageId} · ${queue.hamSurahName} (${queue.hamJuzNo}. Cüz)',
            btnText: queue.isHamDoneToday ? 'Pekiştir' : 'Ezber Atölyesi',
            btnColor: const Color(0xFF10B981),
            onTap: () => onStartWorkshop != null ? onStartWorkshop!(queue.hamPageId) : onStartMode('Talim', queue.hamPageId),
            primaryText: primaryTextColor,
            secondaryText: secondaryTextColor,
          ),
          Divider(height: 20, color: borderStroke),
          MemorizationVazifeRow(
            iconEmoji: '🟡',
            title: '2. Yakın Tekrar (Pişmiş)',
            subtitle: pismisSubtitle,
            btnText: pismisFirst != null ? 'Tekrar Et' : 'Örnek Çalış',
            btnColor: const Color(0xFFF59E0B),
            onTap: () => onStartMode('Bosluk', pismisFirst?.plan.pageId ?? queue.hamPageId),
            primaryText: primaryTextColor,
            secondaryText: secondaryTextColor,
          ),
          Divider(height: 20, color: borderStroke),
          MemorizationVazifeRow(
            iconEmoji: '🟢',
            title: '3. Uzak Tekrar (Has · FSRS)',
            subtitle: hasSubtitle,
            btnText: hasFirst != null ? 'Muhafaza Et' : 'Bağlama',
            btnColor: const Color(0xFF0284C7),
            onTap: () => onStartMode('Baglama', hasFirst?.plan.pageId ?? queue.hamPageId),
            primaryText: primaryTextColor,
            secondaryText: secondaryTextColor,
          ),
          if (queue.hasRebalanceSuggestion && onRebalanceOverdue != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onRebalanceOverdue,
                icon: const Icon(Icons.balance_rounded, size: 16),
                label: Text(
                  '${queue.overdueCount} Gecikmiş Tekrarı Günlere Dengele',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class MemorizationVazifeRow extends StatelessWidget {
  final String iconEmoji;
  final String title;
  final String subtitle;
  final String btnText;
  final Color btnColor;
  final VoidCallback onTap;
  final Color primaryText;
  final Color secondaryText;

  const MemorizationVazifeRow({
    super.key,
    required this.iconEmoji,
    required this.title,
    required this.subtitle,
    required this.btnText,
    required this.btnColor,
    required this.onTap,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(iconEmoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: secondaryText),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: btnColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: onTap,
          child: Text(
            btnText,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
