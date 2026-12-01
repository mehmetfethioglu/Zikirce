import 'package:flutter/material.dart';

import '../../../../data/models/player_progress.dart';

/// Tactile 3D beveled jewel letter tile harmonized with Cuhela's warm cream,
/// gold, terracotta and Iznik emerald palette.
class MatrixLetterTile extends StatelessWidget {
  const MatrixLetterTile({
    super.key,
    required this.row,
    required this.col,
    required this.letter,
    required this.cellSize,
    required this.gap,
    required this.solvedColor,
    required this.isHinted,
    required this.isActive,
  });

  final int row;
  final int col;
  final String letter;
  final double cellSize;
  final double gap;
  final Color? solvedColor;
  final bool isHinted;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final style = _TileVisualStyle.resolve(
      solvedColor: solvedColor,
      isHinted: isHinted,
      isActive: isActive,
    );
    final radius = BorderRadius.circular(cellSize * 0.28);

    return Positioned(
      left: col * (cellSize + gap),
      top: row * (cellSize + gap),
      width: cellSize,
      height: cellSize,
      child: Semantics(
        label: '$letter harfi, satır ${row + 1}, sütun ${col + 1}',
        selected: isActive,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 110),
          scale: isActive ? 1.09 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: style.gradientColors,
                stops: const [0.0, 0.55, 1.0],
              ),
              borderRadius: radius,
              border: Border.all(
                color: style.borderColor,
                width: isActive || isHinted ? 1.8 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: style.bevelColor,
                  offset: Offset(0, isActive ? 1.5 : 3.5),
                  blurRadius: 0,
                ),
                if (style.glowColor != null)
                  BoxShadow(
                    color: style.glowColor!,
                    blurRadius: isActive ? 12 : 8,
                    spreadRadius: isActive ? 1.0 : 0.0,
                  ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 2.5,
                  left: cellSize * 0.16,
                  right: cellSize * 0.16,
                  child: Container(
                    height: (cellSize * 0.14).clamp(3.0, 6.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                Text(
                  letter,
                  style: TextStyle(
                    fontSize: (cellSize * 0.46).clamp(14.0, 24.0),
                    fontWeight: FontWeight.w900,
                    color: style.fgColor,
                    height: 1.0,
                    shadows: style.textShadow,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TileVisualStyle {
  const _TileVisualStyle({
    required this.gradientColors,
    required this.bevelColor,
    required this.borderColor,
    required this.fgColor,
    this.glowColor,
    this.textShadow,
  });

  final List<Color> gradientColors;
  final Color bevelColor;
  final Color borderColor;
  final Color fgColor;
  final Color? glowColor;
  final List<Shadow>? textShadow;

  static _TileVisualStyle resolve({
    required Color? solvedColor,
    required bool isHinted,
    required bool isActive,
  }) {
    if (isActive) {
      return const _TileVisualStyle(
        gradientColors: [
          Color(0xFFF6E2B3),
          Color(0xFFE7A84E),
          Color(0xFFD96C2C),
        ],
        bevelColor: Color(0xFF8C3B10),
        borderColor: Color(0xFFFFFDF8),
        fgColor: Colors.white,
        glowColor: Color(0x88E7A84E),
        textShadow: [
          Shadow(color: Color(0x55000000), offset: Offset(0, 1), blurRadius: 2),
        ],
      );
    }

    if (solvedColor != null) {
      final top = Color.lerp(solvedColor, const Color(0xFFFFFDF8), 0.36)!;
      final bot = Color.lerp(solvedColor, const Color(0xFF1B363E), 0.24)!;
      final bevel = Color.lerp(solvedColor, const Color(0xFF102228), 0.56)!;
      final isLight = solvedColor.computeLuminance() > 0.45;
      return _TileVisualStyle(
        gradientColors: [top, solvedColor, bot],
        bevelColor: bevel,
        borderColor: const Color(0xFFF6E2B3).withValues(alpha: 0.60),
        fgColor: isLight ? const Color(0xFF1B363E) : Colors.white,
        glowColor: solvedColor.withValues(alpha: 0.35),
        textShadow: isLight
            ? null
            : const [
                Shadow(
                  color: Color(0x4D000000),
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
      );
    }

    if (isHinted) {
      return const _TileVisualStyle(
        gradientColors: [
          Color(0xFFFFFDF8),
          Color(0xFFF6E2B3),
          Color(0xFFE7A84E),
        ],
        bevelColor: Color(0xFFB35018),
        borderColor: Color(0xFFD96C2C),
        fgColor: Color(0xFFD96C2C),
        glowColor: Color(0x66E7A84E),
      );
    }

    return const _TileVisualStyle(
      gradientColors: [
        Color(0xFFFFFDF8),
        Color(0xFFFAF0D4),
        Color(0xFFF6E2B3),
      ],
      bevelColor: Color(0xFFC4A56A),
      borderColor: Color(0xFFFFFDF8),
      fgColor: Color(0xFF1B363E),
    );
  }
}

/// Helper to build a cell key matching [PlayerProgress.cellKey].
String matrixHintCellKey(int row, int col) => PlayerProgress.cellKey(row, col);
