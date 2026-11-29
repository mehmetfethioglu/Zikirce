import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../state/profile_achievements.dart';

/// Modern horizontally scrollable circular badges with progress arcs.
class CircularBadgesCarousel extends StatelessWidget {
  const CircularBadgesCarousel({super.key, required this.badges});

  final List<AchievementBadge> badges;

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
            Text('Başarımlar', style: theme.textTheme.titleLarge),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: palette.arenaGold.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: palette.inkOutline, width: 1.2),
              ),
              child: Text(
                '$unlockedCount / ${badges.length}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: palette.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 124,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: badges.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) => _CircularBadgeItem(
              badge: badges[index],
              onTap: () => _showBadgeDetails(context, badges[index]),
            ),
          ),
        ),
      ],
    );
  }

  void _showBadgeDetails(BuildContext context, AchievementBadge badge) {
    final palette = context.palette;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              badge.icon,
              color: badge.unlocked ? palette.warm : palette.inkMuted,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(badge.title)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(badge.subtitle),
            const SizedBox(height: 10),
            Text(
              badge.unlocked
                  ? 'Durum: Kazanıldı!'
                  : 'İlerleme: ${badge.progressText}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: badge.unlocked ? palette.accent : palette.inkMuted,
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
  const _CircularBadgeItem({required this.badge, required this.onTap});

  final AchievementBadge badge;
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            _CircularMedallion(badge: badge, fraction: fraction),
            const SizedBox(height: 6),
            Text(
              badge.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: badge.unlocked ? palette.ink : palette.inkMuted,
              ),
            ),
            Text(
              badge.unlocked ? 'Kazanıldı' : badge.progressText,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: badge.unlocked ? palette.accent : palette.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularMedallion extends StatelessWidget {
  const _CircularMedallion({required this.badge, required this.fraction});

  final AchievementBadge badge;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: CustomPaint(
            painter: _BadgeArcPainter(
              fraction: fraction,
              trackColor: palette.border,
              fillColor: badge.unlocked ? palette.arenaGold : palette.accent,
            ),
            child: Center(
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: badge.unlocked
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [palette.arenaGold, palette.arenaGoldDeep],
                        )
                      : null,
                  color: badge.unlocked ? null : palette.surfaceMuted,
                  border: Border.all(
                    color: badge.unlocked ? palette.inkOutline : palette.border,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  badge.icon,
                  size: 26,
                  color: badge.unlocked ? palette.inkOutline : palette.inkMuted,
                ),
              ),
            ),
          ),
        ),
        if (!badge.unlocked)
          Positioned(
            right: 2,
            bottom: 2,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surface,
                border: Border.all(color: palette.border, width: 1.2),
              ),
              child: Icon(Icons.lock_rounded, size: 11, color: palette.inkMuted),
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
