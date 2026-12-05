import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import 'halil_sprite_direction.dart';
import 'town_asset_loader.dart';
import 'town_camera_helper.dart';
import 'town_canvas_painter.dart';
import 'town_loot_models.dart';
import 'town_map_data.dart';
import 'town_twilight_palette.dart';
import 'virtual_joystick_pad.dart';

/// Descriptor for an invisible accessible tap target over a 2.5D landmark.
@immutable
class TownHotspotItem {
  const TownHotspotItem({
    required this.anchor,
    required this.semanticLabel,
  });

  final TownBuildingAnchor anchor;
  final String semanticLabel;
}

/// Interactive pan/zoom canvas layer rendering the 2.5D twilight town with zero text clutter.
class TownInteractiveStage extends StatelessWidget {
  const TownInteractiveStage({
    super.key,
    required this.transformController,
    required this.stageSize,
    required this.townRect,
    required this.isWalkingRoute,
    required this.assets,
    required this.halilPos,
    required this.halilDir,
    required this.isWalking,
    required this.walkFrame,
    required this.entryFade,
    required this.destinationRipple,
    required this.landmarks,
    required this.hotspots,
    required this.unlockedAnchorIds,
    required this.selectedAnchorId,
    required this.daily27Completed,
    required this.onMapTap,
    this.progressedAnchorIds = const {},
    this.completedAnchorIds = const {},
    this.activePackAnchorId,
    this.lootDrops = const [],
    this.lootSpawnScale = 1.0,
    this.floatingPops = const [],
    this.popProgress = 0.0,
  });

  final TransformationController transformController;
  final Size stageSize;
  final Rect townRect;
  final bool isWalkingRoute;
  final LoadedTownAssets assets;
  final Offset halilPos;
  final HalilDirection halilDir;
  final bool isWalking;
  final int walkFrame;
  final double entryFade;
  final Offset? destinationRipple;
  final List<TownBuildingAnchor> landmarks;
  final List<TownHotspotItem> hotspots;
  final Set<String> unlockedAnchorIds;
  final Set<String> progressedAnchorIds;
  final Set<String> completedAnchorIds;
  final String? selectedAnchorId;
  final String? activePackAnchorId;
  final bool daily27Completed;
  final List<TownLootDrop> lootDrops;
  final double lootSpawnScale;
  final List<TownLootPop> floatingPops;
  final double popProgress;
  final ValueChanged<TapUpDetails> onMapTap;

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: transformController,
      constrained: false,
      boundaryMargin: EdgeInsets.zero,
      minScale: 1.0,
      maxScale: 3.2,
      panEnabled: !isWalkingRoute,
      scaleEnabled: !isWalkingRoute,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: onMapTap,
        child: SizedBox(
          width: stageSize.width,
          height: stageSize.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: TownCanvasPainter(
                    assets: assets,
                    townRect: townRect,
                    halilNormPos: halilPos,
                    halilDir: halilDir,
                    isWalking: isWalking,
                    spriteFrameIndex: walkFrame,
                    entryFade: entryFade,
                    destinationRipple: destinationRipple,
                    landmarks: landmarks,
                    unlockedAnchorIds: unlockedAnchorIds,
                    progressedAnchorIds: progressedAnchorIds,
                    completedAnchorIds: completedAnchorIds,
                    selectedAnchorId: selectedAnchorId,
                    activePackAnchorId: activePackAnchorId,
                    daily27Completed: daily27Completed,
                    lootDrops: lootDrops,
                    lootSpawnScale: lootSpawnScale,
                    floatingPops: floatingPops,
                    popProgress: popProgress,
                  ),
                ),
              ),
              for (final spot in hotspots)
                _SemanticLandmarkHotspot(spot: spot, stageSize: stageSize, townRect: townRect),
            ],
          ),
        ),
      ),
    );
  }
}

class _SemanticLandmarkHotspot extends StatelessWidget {
  const _SemanticLandmarkHotspot({
    required this.spot,
    required this.stageSize,
    required this.townRect,
  });

  final TownHotspotItem spot;
  final Size stageSize;
  final Rect townRect;

  @override
  Widget build(BuildContext context) {
    final pos = normToStage(spot.anchor.baseOffset, townRect);
    final diameter = (spot.anchor.hitRadius * 1.15 * math.min(townRect.width, townRect.height)).clamp(20.0, 76.0);
    final left = (pos.dx - diameter * 0.5)
        .clamp(0.0, (stageSize.width - diameter).clamp(0.0, stageSize.width));
    final top = (pos.dy - diameter * 0.5)
        .clamp(0.0, (stageSize.height - diameter).clamp(0.0, stageSize.height));

    return Positioned(
      left: left,
      top: top,
      width: diameter,
      height: diameter,
      child: Semantics(
        button: true,
        label: spot.semanticLabel,
        child: ColoredBox(
          key: Key('landmark_${spot.anchor.id}'),
          color: Colors.transparent,
        ),
      ),
    );
  }
}

/// Bottom-right icon-only dock showing recenter, joystick toggle, and virtual joystick.
class JoystickCornerDock extends StatelessWidget {
  const JoystickCornerDock({
    super.key,
    required this.showJoystick,
    required this.palette,
    required this.onToggle,
    required this.onRecenter,
    required this.onJoystickChanged,
  });

  final bool showJoystick;
  final AppPalette palette;
  final VoidCallback onToggle;
  final VoidCallback onRecenter;
  final ValueChanged<Offset> onJoystickChanged;

  @override
  Widget build(BuildContext context) {
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CircularDockIconButton(
          icon: Icons.my_location_rounded,
          tooltip: 'Haritayı ortala',
          active: false,
          onTap: onRecenter,
        ),
        const SizedBox(width: 8),
        _CircularDockIconButton(
          icon: Icons.sports_esports_rounded,
          tooltip: showJoystick ? 'Gezgin kumandasını gizle' : 'Gezgin kumandası',
          active: showJoystick,
          onTap: onToggle,
        ),
      ],
    );

    if (!showJoystick) return controls;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        controls,
        const SizedBox(height: 8),
        VirtualJoystickPad(
          accentColor: TownTwilightPalette.emeraldGlow,
          onChanged: onJoystickChanged,
        ),
      ],
    );
  }
}

class _CircularDockIconButton extends StatelessWidget {
  const _CircularDockIconButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: active ? TownTwilightPalette.emerald : TownTwilightPalette.hudSurface,
            shape: BoxShape.circle,
            border: Border.all(
              color: active
                  ? TownTwilightPalette.goldSoft
                  : TownTwilightPalette.gold.withValues(alpha: 0.48),
              width: 1.3,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x55091518), blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          child: Icon(
            icon,
            size: 18,
            color: active ? Colors.white : TownTwilightPalette.goldSoft,
          ),
        ),
      ),
    );
  }
}
