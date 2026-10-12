import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/isometric_map/game/halil_character_controller.dart';
import 'package:lugat/features/isometric_map/providers/arcade_puzzle_provider.dart';

class WordPuzzleGroundOverlay extends ConsumerStatefulWidget {
  final HalilState halilState;

  const WordPuzzleGroundOverlay({
    super.key,
    required this.halilState,
  });

  @override
  ConsumerState<WordPuzzleGroundOverlay> createState() => _WordPuzzleGroundOverlayState();
}

class _WordPuzzleGroundOverlayState extends ConsumerState<WordPuzzleGroundOverlay> {
  void _handleTouch(Offset localPosition, Size size) {
    final puzzleState = ref.read(arcadePuzzleProvider);
    final grid = puzzleState.grid;
    if (grid.isEmpty) return;

    // Convert local screen touch back to isometric grid row/col
    final halilIso = _worldToScreen(widget.halilState.posX, widget.halilState.posY, size);
    final cx = (halilIso.dx - size.width / 2) * 0.4;
    final cy = (halilIso.dy - size.height / 2) * 0.4;

    int? hitRow;
    int? hitCol;
    double minDistance = 35.0;

    for (int r = 0; r < grid.length; r++) {
      for (int c = 0; c < grid[r].length; c++) {
        final tile = grid[r][c];
        final screenPos = _worldToScreen(tile.worldX, tile.worldY, size, cameraOffsetX: cx, cameraOffsetY: cy);
        final dist = (localPosition - screenPos).distance;
        if (dist < minDistance) {
          minDistance = dist;
          hitRow = r;
          hitCol = c;
        }
      }
    }

    if (hitRow != null && hitCol != null) {
      ref.read(arcadePuzzleProvider.notifier).selectTile(hitRow, hitCol);
    }
  }

  Offset _worldToScreen(double wx, double wy, Size size, {double cameraOffsetX = 0, double cameraOffsetY = 0}) {
    final centerX = size.width / 2 - cameraOffsetX;
    final centerY = size.height / 2 - cameraOffsetY;
    final isoX = (wx - wy) * 45.0;
    final isoY = (wx + wy) * 26.0;
    return Offset(centerX + isoX, centerY + isoY);
  }

  @override
  Widget build(BuildContext context) {
    final puzzleState = ref.watch(arcadePuzzleProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        return GestureDetector(
          onPanStart: (details) => _handleTouch(details.localPosition, size),
          onPanUpdate: (details) => _handleTouch(details.localPosition, size),
          onPanEnd: (_) => ref.read(arcadePuzzleProvider.notifier).releaseSelection(),
          behavior: HitTestBehavior.translucent,
          child: Stack(
            children: [
              // Word Selection Live Preview Pill
              if (puzzleState.currentSelectedText.isNotEmpty)
                Positioned(
                  top: 100,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B5E20),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          )
                        ],
                      ),
                      child: Text(
                        puzzleState.currentSelectedText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
