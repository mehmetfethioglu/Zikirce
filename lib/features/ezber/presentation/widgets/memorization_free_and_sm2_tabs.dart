import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../kuran/presentation/screens/mushaf_screen.dart';
import '../../domain/hifz_fsrs_models.dart';

class MemorizationFreeReadingTab extends StatelessWidget {
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;

  const MemorizationFreeReadingTab({
    super.key,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Cüzler ve Hızlı Gezinim',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: primaryTextColor,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemCount: 30,
          itemBuilder: (context, idx) {
            final juzNo = idx + 1;
            final startPage = SurahDataProvider.getJuzStartPage(juzNo);
            return InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MushafScreen(initialPage: startPage),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderStroke),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$juzNo.',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: accentColor,
                      ),
                    ),
                    Text(
                      'Cüz',
                      style: TextStyle(fontSize: 9.5, color: secondaryTextColor),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class MemorizationSm2Tab extends StatelessWidget {
  final AsyncValue<HifzDailyQueue> queueAsync;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final VoidCallback onAddPage;
  final ValueChanged<int> onPracticePage;
  final VoidCallback? onRebalanceOverdue;
  final bool shrinkWrap;

  const MemorizationSm2Tab({
    super.key,
    required this.queueAsync,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.onAddPage,
    required this.onPracticePage,
    this.onRebalanceOverdue,
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return queueAsync.when(
      data: (queue) {
        final items = queue.allSortedStatuses;
        if (items.isEmpty) {
          return _FsrsEmptyState(
            accentColor: accentColor,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            onAddPage: onAddPage,
          );
        }
        return ListView.separated(
          shrinkWrap: shrinkWrap,
          physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
          padding: shrinkWrap
              ? EdgeInsets.zero
              : const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: items.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, idx) {
            if (idx == 0) {
              return _FsrsHealthSummaryHeader(
                queue: queue,
                cardBg: cardBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
                accentColor: accentColor,
                onRebalanceOverdue: onRebalanceOverdue,
              );
            }
            final status = items[idx - 1];
            return _FsrsPlanCard(
              status: status,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              accentColor: accentColor,
              onPractice: () => onPracticePage(status.plan.pageId),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Hata: $err')),
    );
  }
}

class _FsrsHealthSummaryHeader extends StatelessWidget {
  final HifzDailyQueue queue;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final VoidCallback? onRebalanceOverdue;

  const _FsrsHealthSummaryHeader({
    required this.queue,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    this.onRebalanceOverdue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(18), border: Border.all(color: borderStroke)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology_rounded, color: accentColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hafıza Sağlığı: %${queue.memoryHealthPercent}',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: primaryTextColor),
                ),
              ),
              Text(
                '${queue.totalDueCount} vakti gelen',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: queue.totalDueCount > 0 ? const Color(0xFFEF4444) : accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${queue.fadingPagesCount} sayfa solma sınırında · FSRS stabilite takip aktif', style: TextStyle(fontSize: 11, color: secondaryTextColor)),
          if (queue.hasRebalanceSuggestion && onRebalanceOverdue != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onRebalanceOverdue,
                child: Text('Birikmiş ${queue.overdueCount} Tekrarı Günlere Yay', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FsrsEmptyState extends StatelessWidget {
  final Color accentColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onAddPage;

  const _FsrsEmptyState({
    required this.accentColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onAddPage,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.psychology_rounded, size: 56, color: accentColor),
          const SizedBox(height: 14),
          Text('Henüz ezber planı eklenmedi.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryTextColor)),
          const SizedBox(height: 6),
          Text('FSRS aralıklı tekrar motoru için sayfa ekleyin.', style: TextStyle(fontSize: 12, color: secondaryTextColor)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Sayfa Ekle'),
            onPressed: onAddPage,
          ),
        ],
      ),
    );
  }
}

class _FsrsPlanCard extends StatelessWidget {
  final HifzPageStatus status;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final VoidCallback onPractice;

  const _FsrsPlanCard({
    required this.status,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final plan = status.plan;
    final surahName = SurahDataProvider.getSurahNameForPage(plan.pageId);
    final highlightColor =
        status.isDue ? const Color(0xFFEF4444) : status.stage.color;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: status.isDue ? const Color(0xFFEF4444) : borderStroke, width: status.isDue ? 1.5 : 1),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: highlightColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: Text('${plan.pageId}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: highlightColor)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Sayfa ${plan.pageId} · $surahName',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: primaryTextColor),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('${status.stage.emoji} ${status.stage.label}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: status.stage.color)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  status.isDue
                      ? '⚠️ Tekrar Vakti Geldi · Hafıza %${status.retrievabilityPercent}'
                      : 'Hafıza %${status.retrievabilityPercent} · Aralık: ${plan.intervalDays} Gün · Tekrar: ${plan.timesReviewed}',
                  style: TextStyle(
                    fontSize: 11,
                    color: status.isDue ? const Color(0xFFEF4444) : secondaryTextColor,
                    fontWeight: status.isDue ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: highlightColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: onPractice,
            child: const Text('Çalış', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
