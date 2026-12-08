import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../lobby/world_25d/town_twilight_palette.dart';
import '../../state/profile_achievements.dart';

/// Circular achievement badges shown either as a horizontal carousel or as a
/// 3-column Twilight grid inside the redesigned Profile tab.
class CircularBadgesCarousel extends StatelessWidget {
  const CircularBadgesCarousel({
    super.key,
    required this.badges,
    this.twilightGrid = false,
  });

  final List<AchievementBadge> badges;
  final bool twilightGrid;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final unlockedCount = badges.where((b) => b.unlocked).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Başarımlar',
              style: twilightGrid
                  ? const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: TownTwilightPalette.hudText,
                    )
                  : theme.textTheme.titleLarge,
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: twilightGrid
                    ? TownTwilightPalette.hudBg
                    : palette.arenaGold.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: twilightGrid
                      ? TownTwilightPalette.gold.withValues(alpha: 0.65)
                      : palette.inkOutline,
                  width: 1.2,
                ),
              ),
              child: Text(
                '$unlockedCount / ${badges.length}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: twilightGrid ? TownTwilightPalette.goldSoft : palette.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (twilightGrid)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: badges.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, index) => _CircularBadgeItem(
              badge: badges[index],
              twilight: true,
              onTap: () => _showBadgeDetails(context, badges[index]),
            ),
          )
        else
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: badges.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _CircularBadgeItem(
                badge: badges[index],
                twilight: false,
                onTap: () => _showBadgeDetails(context, badges[index]),
              ),
            ),
          ),
      ],
    );
  }

  void _showBadgeDetails(BuildContext context, AchievementBadge badge) {
    final palette = context.palette;
    final dark = twilightGrid;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: dark ? TownTwilightPalette.hudBg : null,
        title: Row(
          children: [
            Icon(badge.icon, color: badge.unlocked ? (dark ? TownTwilightPalette.gold : palette.warm) : (dark ? TownTwilightPalette.hudTextMuted : palette.inkMuted)),
            const SizedBox(width: 8),
            Expanded(child: Text(badge.title, style: dark ? const TextStyle(color: TownTwilightPalette.hudText) : null)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(badge.subtitle, style: dark ? const TextStyle(color: TownTwilightPalette.hudTextMuted) : null),
            const SizedBox(height: 10),
            Text(
              badge.unlocked ? 'Durum: Kazanıldı!' : 'İlerleme: ${badge.progressText}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: badge.unlocked ? (dark ? TownTwilightPalette.emeraldGlow : palette.accent) : (dark ? TownTwilightPalette.hudTextMuted : palette.inkMuted),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}

class _CircularBadgeItem extends StatelessWidget {
  const _CircularBadgeItem({
    required this.badge,
    required this.twilight,
    required this.onTap,
  });

  final AchievementBadge badge;
  final bool twilight;
  final VoidCallback onTap;

  double _parseFraction(String progressText) {
    if (badge.unlocked) return 1.0;
    final parts = progressText.split('/');
    if (parts.length != 2) return 0.0;
    final cur = double.tryParse(parts[0].trim()) ?? 0;
    final maxVal = double.tryParse(parts[1].trim()) ?? 1;
    if (maxVal <= 0) return 0.0;
    return (cur / maxVal).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fraction = _parseFraction(badge.progressText);
    final titleColor = twilight
        ? (badge.unlocked ? TownTwilightPalette.hudText : TownTwilightPalette.hudTextMuted)
        : (badge.unlocked ? palette.ink : palette.inkMuted);
    final statusColor = twilight
        ? (badge.unlocked ? TownTwilightPalette.goldSoft : TownTwilightPalette.hudTextMuted)
        : (badge.unlocked ? palette.accent : palette.inkMuted);

    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CircularMedallion(badge: badge, fraction: fraction, twilight: twilight),
        const SizedBox(height: 6),
        Text(
          badge.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: titleColor),
        ),
        Text(
          badge.unlocked ? 'Kazanıldı' : badge.progressText,
          maxLines: 1,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor),
        ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: twilight
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: TownTwilightPalette.hudBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: badge.unlocked
                      ? TownTwilightPalette.gold.withValues(alpha: 0.65)
                      : TownTwilightPalette.hudBorder,
                  width: 1.2,
                ),
              ),
              child: content,
            )
          : SizedBox(width: 84, child: content),
    );
  }
}

class _CircularMedallion extends StatelessWidget {
  const _CircularMedallion({required this.badge, required this.fraction, required this.twilight});

  final AchievementBadge badge;
  final double fraction;
  final bool twilight;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final track = twilight ? TownTwilightPalette.hudBorder : palette.border;
    final fill = badge.unlocked ? (twilight ? TownTwilightPalette.gold : palette.arenaGold) : (twilight ? TownTwilightPalette.emeraldGlow : palette.accent);
    final ringBorder = badge.unlocked ? (twilight ? TownTwilightPalette.goldSoft : palette.inkOutline) : track;
    final lockedMuted = twilight ? TownTwilightPalette.hudTextMuted : palette.inkMuted;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: twilight ? 62 : 72,
          height: twilight ? 62 : 72,
          child: CustomPaint(
            painter: _BadgeArcPainter(fraction: fraction, trackColor: track, fillColor: fill),
            child: Center(
              child: Container(
                width: twilight ? 50 : 58,
                height: twilight ? 50 : 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: badge.unlocked ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [palette.arenaGold, palette.arenaGoldDeep]) : null,
                  color: badge.unlocked ? null : (twilight ? TownTwilightPalette.hudSurface : palette.surfaceMuted),
                  border: Border.all(color: ringBorder, width: 1.5),
                ),
                child: Icon(badge.icon, size: twilight ? 22 : 26, color: badge.unlocked ? palette.inkOutline : lockedMuted),
              ),
            ),
          ),
        ),
        if (!badge.unlocked)
          Positioned(
            right: 2,
            bottom: 2,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: twilight ? TownTwilightPalette.hudBg : palette.surface,
                border: Border.all(color: track, width: 1.2),
              ),
              child: Icon(Icons.lock_rounded, size: 10, color: lockedMuted),
            ),
          ),
      ],
    );
  }
}

class _BadgeArcPainter extends CustomPainter {
  const _BadgeArcPainter({
    required this.fraction,
    required this.trackColor,
    required this.fillColor,
  });

  final double fraction;
  final Color trackColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - stroke;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (fraction > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * fraction,
        false,
        Paint()
          ..color = fillColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BadgeArcPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.trackColor != trackColor;
}
