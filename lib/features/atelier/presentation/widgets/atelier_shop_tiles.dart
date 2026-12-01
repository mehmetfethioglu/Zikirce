import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/models/shop_item.dart';
import '../../../lobby/domain/medrese_catalog.dart';

class StreakFreezeCard extends StatelessWidget {
  const StreakFreezeCard({
    super.key,
    required this.freezeCount,
    required this.onTap,
  });

  final int freezeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF3E89C4).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.ac_unit_rounded,
                color: Color(0xFF3E89C4),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buz Kalkanı ($freezeCount adet)',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '1 gün kaçırsan bile günlük serini korur.',
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: palette.warmSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${ShopCatalog.streakFreezePrice} puan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.warm,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PackShopTile extends StatelessWidget {
  const PackShopTile({
    super.key,
    required this.pack,
    required this.totalQuotes,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  final QuotePack pack;
  final int totalQuotes;
  final bool unlocked;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final spec = MedreseCatalog.forPack(pack);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? palette.accent : palette.border,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: unlocked ? palette.accentSoft : palette.warmSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                unlocked ? Icons.auto_stories_rounded : Icons.lock_rounded,
                color: unlocked ? palette.accent : palette.warm,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(spec.name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    '${spec.city} • ${spec.yearLabel} • $totalQuotes söz',
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? palette.accentSoft
                    : (unlocked ? palette.surfaceMuted : palette.warmSoft),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                selected ? 'Seçili' : (unlocked ? 'Seç' : '${pack.price} puan'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? palette.accent
                      : (unlocked ? palette.ink : palette.warm),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShareThemeShopCard extends StatelessWidget {
  const ShareThemeShopCard({
    super.key,
    required this.spec,
    required this.owned,
    required this.equipped,
    required this.onTap,
  });

  final ShareCardThemeSpec spec;
  final bool owned;
  final bool equipped;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 146,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: equipped ? palette.accent : palette.border,
            width: equipped ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [spec.bgStart, spec.bgEnd],
                  ),
                  border: Border.all(color: spec.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spec.tagline,
                      style: TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: spec.accent,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '“Mânâ…”',
                      style: TextStyle(
                        fontFamily: AppTheme.serifFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: spec.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(width: 18, height: 1.5, color: spec.accent),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              spec.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              equipped ? 'Seçili' : (owned ? 'Kullan' : '${spec.price} puan'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: equipped
                    ? palette.accent
                    : (owned ? palette.inkMuted : palette.warm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
