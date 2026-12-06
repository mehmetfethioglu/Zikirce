import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../runner/domain/runner_engine.dart';
import '../../../runner/presentation/runner_perspective_painter.dart';

class HalilGreetingBadge extends StatefulWidget {
  const HalilGreetingBadge({super.key});

  @override
  State<HalilGreetingBadge> createState() => _HalilGreetingBadgeState();
}

class _HalilGreetingBadgeState extends State<HalilGreetingBadge> {
  ui.Image? _idleSheet;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadHalil());
  }

  Future<void> _loadHalil() async {
    try {
      final data =
          await rootBundle.load('assets/world_25d/halil_idle_sheet.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (_disposed || !mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _idleSheet = frame.image);
    } catch (_) {
      return;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _idleSheet?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.inkOutline, width: 1.3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFA7B77D),
              shape: BoxShape.circle,
              border: Border.all(color: palette.accent, width: 1.5),
            ),
            child: CustomPaint(painter: _HalilSpritePortraitPainter(_idleSheet)),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'Selâm! Ben Halil, ilim yolculuğuna hazır mısın?',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: palette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HalilSpritePortraitPainter extends CustomPainter {
  const _HalilSpritePortraitPainter(this.sheet);
  final ui.Image? sheet;

  @override
  void paint(Canvas canvas, Size size) {
    if (sheet == null) {
      canvas.drawCircle(
        size.center(Offset.zero),
        size.width * 0.25,
        Paint()..color = const Color(0xFFD99A3B),
      );
      return;
    }
    canvas.drawImageRect(
      sheet!,
      const Rect.fromLTWH(0, 0, 160, 160),
      Rect.fromLTWH(2, 2, size.width - 4, size.height - 4),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _HalilSpritePortraitPainter oldDelegate) =>
      oldDelegate.sheet != sheet;
}

class OnboardingStorySlide extends StatelessWidget {
  const OnboardingStorySlide({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.visual,
    this.badge,
  });

  final String eyebrow;
  final String title;
  final String body;
  final Widget visual;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          visual,
          if (badge != null) ...[
            const SizedBox(height: 14),
            Center(child: badge!),
          ],
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                eyebrow,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

List<Widget> buildOnboardingStorySlides(AppPalette palette) {
  return [
    OnboardingStorySlide(
      eyebrow: 'CEHALETTEN HİKMETE KOŞ',
      title: 'İlim Yolculuğuna Hoş Geldin',
      body:
          'Cehalet yırtıcılarından kaçarken altınları topla ve oturum süresi kazan; süren dolarken ışıklı Medreseye sığınıp kelime çöz!',
      badge: const HalilGreetingBadge(),
      visual: Container(
        height: 210,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.inkOutline, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: palette.inkOutline.withValues(alpha: 0.22),
              offset: const Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: const CustomPaint(
          painter: RunnerPerspectivePainter(
            state: RunnerState(
              phase: RunnerPhase.running,
              predatorProximity: 0.55,
              coins: [
                RunnerCoin(id: 1, lane: 1, z: 0.45),
                RunnerCoin(id: 2, lane: 1, z: 0.65),
              ],
            ),
          ),
        ),
      ),
    ),
    OnboardingStorySlide(
      eyebrow: 'KELİME AVI & VECİZE',
      title: 'Kelimeleri Bul, Vecizeleri Aç',
      body:
          'Harf matrisinde parmağını kaydırarak gizli kelimeleri keşfet. Her kelime Osmanlıca-Türkçe anlamı ve vecize ipuçlarıyla derinleşir.',
      visual: GameTactileCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
        borderRadius: 24,
        elevationDepth: 4,
        child: Column(
          children: [
            const FittedBox(
              fit: BoxFit.scaleDown,
              child: CuhelaTileLogo(tileSize: 32),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final ch in const ['H', 'İ', 'K', 'M', 'E', 'T'])
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6E2B3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: palette.inkOutline, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFC4A56A),
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      ch,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1B363E),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    OnboardingStorySlide(
      eyebrow: 'GÜNLÜK MEYDAN OKUMA',
      title: '27 Soru & Divan Ligi',
      body:
          'Her gün Balıklıgöl’de 27 harflik lügat turunu tamamla, serini koru ve 5 kademeli Divan Ligi’nde adını üst sıralara taşı.',
      visual: GameTactileCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        borderRadius: 24,
        elevationDepth: 4,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (idx, item) in [
              (Icons.water_rounded, '27 Soru', palette.accent),
              (Icons.emoji_events_rounded, 'Divan Ligi', palette.arenaGold),
              (Icons.local_fire_department_rounded, 'Günlük Seri', palette.coral),
            ].indexed) ...[
              if (idx > 0) const SizedBox(width: 6),
              Expanded(
                child: _EmblemPill(
                  icon: item.$1,
                  label: item.$2,
                  color: item.$3,
                  palette: palette,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  ];
}

class _EmblemPill extends StatelessWidget {
  const _EmblemPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.palette,
  });

  final IconData icon;
  final String label;
  final Color color;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            shape: BoxShape.circle,
            border: Border.all(color: palette.inkOutline, width: 1.5),
          ),
          child: Icon(icon, size: 28, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: palette.ink,
          ),
        ),
      ],
    );
  }
}
