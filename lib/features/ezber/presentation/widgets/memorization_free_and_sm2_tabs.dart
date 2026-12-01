import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../kuran/presentation/screens/mushaf_screen.dart';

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
  final AsyncValue<List<MemorizationPlan>> plansAsync;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final VoidCallback onAddPage;
  final ValueChanged<int> onPracticePage;

  const MemorizationSm2Tab({
    super.key,
    required this.plansAsync,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.onAddPage,
    required this.onPracticePage,
  });

  @override
  Widget build(BuildContext context) {
    return plansAsync.when(
      data: (plans) {
        if (plans.isEmpty) {
          return _Sm2EmptyState(
            accentColor: accentColor,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            onAddPage: onAddPage,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: plans.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, idx) {
            final plan = plans[idx];
            final isDue = plan.scheduledReviewDate.isBefore(
              DateTime.now().add(const Duration(hours: 1)),
            );
            return _Sm2PlanCard(
              plan: plan,
              isDue: isDue,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              accentColor: accentColor,
              onPractice: () => onPracticePage(plan.pageId),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Hata: $err')),
    );
  }
}

class _Sm2EmptyState extends StatelessWidget {
  final Color accentColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onAddPage;

  const _Sm2EmptyState({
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
          Text(
            'Henüz ezber planı eklenmedi.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primaryTextColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Aralıklı tekrar algoritması için sayfa ekleyin.',
            style: TextStyle(fontSize: 12, color: secondaryTextColor),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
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

class _Sm2PlanCard extends StatelessWidget {
  final MemorizationPlan plan;
  final bool isDue;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final VoidCallback onPractice;

  const _Sm2PlanCard({
    required this.plan,
    required this.isDue,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final highlightColor = isDue ? const Color(0xFFEF4444) : accentColor;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDue ? const Color(0xFFEF4444) : borderStroke,
          width: isDue ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: highlightColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              '${plan.pageId}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: highlightColor,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sayfa ${plan.pageId}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isDue
                      ? '⚠️ Tekrar Vakti Geldi!'
                      : 'Aralık: ${plan.intervalDays} Gün · Tekrar: ${plan.timesReviewed}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDue ? const Color(0xFFEF4444) : secondaryTextColor,
                    fontWeight: isDue ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: highlightColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: onPractice,
            child: const Text(
              'Çalış',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
