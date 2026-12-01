import 'package:flutter/material.dart';

import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/shop_item.dart';
import '../../state/companion_evolution.dart';

/// Studio 3D evolving companion showcase harmonized with Cuhela's petroleum-teal,
/// parchment-gold, Iznik-emerald and terracotta palette.
class EvolvingCompanionCard extends StatefulWidget {
  const EvolvingCompanionCard({
    super.key,
    required this.progress,
    required this.onLightLantern,
    required this.onOpenAccessories,
  });

  final PlayerProgress progress;
  final VoidCallback onLightLantern;
  final VoidCallback onOpenAccessories;

  @override
  State<EvolvingCompanionCard> createState() => _EvolvingCompanionCardState();
}

class _EvolvingCompanionCardState extends State<EvolvingCompanionCard> {
  bool _bouncing = false;

  void _triggerCheer() {
    setState(() => _bouncing = true);
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _bouncing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final todayKey = TurkishText.dateKey(DateTime.now());
    final stage = CompanionEvaluator.evaluate(widget.progress, todayKey);
    final acc = ShopCatalog.companionAccessoryById(stage.accessoryId);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F5E6A), Color(0xFF274C56), Color(0xFF1B363E)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE7A84E).withValues(alpha: 0.72),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x5513262C),
            offset: Offset(0, 4),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _triggerCheer,
                child: AnimatedScale(
                  scale: _bouncing ? 1.07 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: _Companion3DPortrait(stage: stage),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CompanionInfoColumn(
                  stage: stage,
                  accessoryTitle: acc.id == ShopCatalog.defaultCompanionAccessoryId
                      ? null
                      : acc.title,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TactileGameButton(
                  compact: true,
                  color: stage.isLanternLit
                      ? const Color(0xFF3E8E7E)
                      : const Color(0xFFD96C2C),
                  icon: stage.isLanternLit
                      ? Icons.wb_sunny_rounded
                      : Icons.local_fire_department_rounded,
                  label: stage.isLanternLit
                      ? 'Kandil Aydınlık ✓'
                      : 'Kandili Yak (2 Dk)',
                  onPressed: widget.onLightLantern,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: widget.onOpenAccessories,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFF6E2B3),
                  side: BorderSide(
                    color: const Color(0xFFE7A84E).withValues(alpha: 0.7),
                  ),
                ),
                icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                label: const Text('Aksesuarlar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Companion3DPortrait extends StatelessWidget {
  const _Companion3DPortrait({required this.stage});

  final CompanionStage stage;

  @override
  Widget build(BuildContext context) {
    final idx = stage.stageIndex.clamp(1, 5);
    return Container(
      width: 108,
      height: 108,
      decoration: BoxDecoration(
        color: const Color(0xFF274C56),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: stage.isLanternLit
              ? const Color(0xFFE7A84E)
              : const Color(0xFF3E8E7E),
          width: 1.8,
        ),
        boxShadow: [
          if (stage.isLanternLit)
            BoxShadow(
              color: const Color(0xFFE7A84E).withValues(alpha: 0.40),
              blurRadius: 12,
            ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/companion_stage_$idx.png',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.auto_stories_rounded,
          size: 42,
          color: Color(0xFFF6E2B3),
        ),
      ),
    );
  }
}

class _CompanionInfoColumn extends StatelessWidget {
  const _CompanionInfoColumn({
    required this.stage,
    required this.accessoryTitle,
  });

  final CompanionStage stage;
  final String? accessoryTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFE7A84E).withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            'YOLDAŞ EVRE ${stage.stageIndex}/5 • ${stage.title.toUpperCase()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: Color(0xFFF6E2B3),
              letterSpacing: 0.4,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          stage.subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            height: 1.3,
            color: const Color(0xFFFFFDF8).withValues(alpha: 0.90),
          ),
        ),
        if (accessoryTitle != null) ...[
          const SizedBox(height: 4),
          Text(
            '✦ $accessoryTitle',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFFE7A84E),
            ),
          ),
        ],
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: stage.progressRatio,
            minHeight: 6,
            backgroundColor: const Color(0xFFF6E2B3).withValues(alpha: 0.18),
            valueColor:
                const AlwaysStoppedAnimation<Color>(Color(0xFF3E8E7E)),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          stage.nextStageTitle == null
              ? '${stage.discoveredCount} kelime keşfedildi • Tam Evrim'
              : '${stage.discoveredCount} kelime • ${stage.wordsNeeded} sonra ${stage.nextStageTitle}',
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFFF6E2B3),
          ),
        ),
      ],
    );
  }
}
