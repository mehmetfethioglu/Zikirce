import 'package:flutter/material.dart';

/// Header row with grab handle, badge icon, and hatim completion percentage.
class HatimDetailHeader extends StatelessWidget {
  final String title;
  final int progressPercent;
  final bool isMukabele;
  final Color accentColor;
  final Color primaryTextColor;

  const HatimDetailHeader({
    super.key,
    required this.title,
    required this.progressPercent,
    required this.isMukabele,
    required this.accentColor,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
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
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor.withValues(alpha: 0.15),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(isMukabele ? '🕌' : '📖', style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isMukabele ? 'Mukabele Hatmi' : 'Şahsi Hatim',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '%$progressPercent',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 2x2 metrics grid and optional pace projection banner for a hatim.
class HatimDetailMetricsGrid extends StatelessWidget {
  final int completedPages;
  final int remainingPages;
  final int currentJuz;
  final int pageInJuz;
  final int todayPages;
  final String lastReadLabel;
  final DateTime createdAt;
  final String? estimatedFinishText;
  final Color accentColor;
  final Color surfaceBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const HatimDetailMetricsGrid({
    super.key,
    required this.completedPages,
    required this.remainingPages,
    required this.currentJuz,
    required this.pageInJuz,
    required this.todayPages,
    required this.lastReadLabel,
    required this.createdAt,
    required this.estimatedFinishText,
    required this.accentColor,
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
          children: [
            Expanded(
              child: _HatimMetricTile(
                label: 'Tamamlanan',
                value: '$completedPages / 604',
                subtext: '$remainingPages sayfa kaldı',
                icon: Icons.auto_stories_rounded,
                accentColor: accentColor,
                surfaceBg: surfaceBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HatimMetricTile(
                label: 'Bulunulan Konum',
                value: '$currentJuz. Cüz',
                subtext: '$pageInJuz. sayfasında',
                icon: Icons.bookmark_added_rounded,
                accentColor: accentColor,
                surfaceBg: surfaceBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _HatimMetricTile(
                label: 'Bugün Okunan',
                value: '$todayPages sayfa',
                subtext: todayPages > 0 ? 'Gayretiniz bereketli olsun' : 'Bugün henüz okunmadı',
                icon: Icons.today_rounded,
                accentColor: accentColor,
                surfaceBg: surfaceBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HatimMetricTile(
                label: 'Son Okuma',
                value: lastReadLabel,
                subtext: 'Başlangıç: ${createdAt.day}.${createdAt.month}.${createdAt.year}',
                icon: Icons.history_rounded,
                accentColor: accentColor,
                surfaceBg: surfaceBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
              ),
            ),
          ],
        ),
        if (estimatedFinishText != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accentColor.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Icon(Icons.speed_rounded, size: 16, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    estimatedFinishText!,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: accentColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HatimMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;
  final IconData icon;
  final Color accentColor;
  final Color surfaceBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _HatimMetricTile({
    required this.label,
    required this.value,
    required this.subtext,
    required this.icon,
    required this.accentColor,
    required this.surfaceBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accentColor),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: secondaryTextColor)),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: primaryTextColor)),
          const SizedBox(height: 2),
          Text(subtext, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, color: secondaryTextColor)),
        ],
      ),
    );
  }
}
