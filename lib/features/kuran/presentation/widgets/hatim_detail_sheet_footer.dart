import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../hatim/presentation/widgets/hatim_duasi_modal.dart';

/// 30-juz completion heatmap grid inside HatimDetailBottomSheet.
class HatimJuzProgressGrid extends StatelessWidget {
  final int completedPages;
  final Color accentColor;
  final Color cardBg;
  final Color surfaceBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const HatimJuzProgressGrid({
    super.key,
    required this.completedPages,
    required this.accentColor,
    required this.cardBg,
    required this.surfaceBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('30 Cüz İlerleme Haritası', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: primaryTextColor)),
            Text('${(completedPages / 20.13).floor().clamp(0, 30)} / 30 Cüz', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: secondaryTextColor)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(18), border: Border.all(color: borderStroke)),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.25,
            ),
            itemCount: 30,
            itemBuilder: (context, index) {
              final juzNo = index + 1;
              final start = SurahDataProvider.getJuzStartPage(juzNo);
              final end = (juzNo == 30) ? 605 : SurahDataProvider.getJuzStartPage(juzNo + 1) - 1;
              final isCompleted = completedPages >= end;
              final isCurrent = !isCompleted && completedPages >= start;
              final bg = isCompleted ? accentColor : (isCurrent ? accentColor.withValues(alpha: 0.2) : cardBg);
              final border = (isCompleted || isCurrent) ? accentColor : borderStroke;
              final textCol = isCompleted ? Colors.white : (isCurrent ? accentColor : secondaryTextColor);

              return Container(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: border, width: isCurrent ? 1.5 : 1),
                ),
                alignment: Alignment.center,
                child: Text(
                  isCompleted ? '✓ $juzNo' : '$juzNo',
                  style: TextStyle(fontSize: 11, fontWeight: isCurrent || isCompleted ? FontWeight.bold : FontWeight.w500, color: textCol),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Bottom action buttons for Hatim dua and resuming reading.
class HatimDetailActionButtons extends StatelessWidget {
  final Hatim hatim;
  final int completedPages;
  final int currentPage;
  final bool isMukabele;
  final Color accentColor;
  final Color primaryTextColor;
  final Color borderStroke;
  final VoidCallback onContinue;

  const HatimDetailActionButtons({
    super.key,
    required this.hatim,
    required this.completedPages,
    required this.currentPage,
    required this.isMukabele,
    required this.accentColor,
    required this.primaryTextColor,
    required this.borderStroke,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB57D15),
              side: BorderSide(color: const Color(0xFFD4AF37).withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              HatimDuasiModal.show(
                context,
                completedHatim: (completedPages >= 604 || hatim.isCompleted) ? hatim : null,
              );
            },
            icon: const Text('🤲', style: TextStyle(fontSize: 16)),
            label: const Text('Matbû Kur’ân Hatim Duasını Oku', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 1,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryTextColor,
                  side: BorderSide(color: borderStroke),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kapat', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 3,
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  onContinue();
                },
                icon: Icon(isMukabele ? Icons.play_arrow_rounded : Icons.auto_stories_rounded, size: 20),
                label: Text(
                  isMukabele ? 'Mukabele Başlat ($currentPage. Sayfa)' : 'Okumaya Devam Et ($currentPage. Sayfa)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
