import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';

/// Tactile squircle letter tile rendered inside the Word Hunt letter matrix.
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
    final palette = context.palette;
    final Color bg;
    final Color fg;
    final Color border;

    if (isActive) {
      bg = palette.coral;
      fg = Colors.white;
      border = palette.inkOutline;
    } else if (solvedColor != null) {
      bg = solvedColor!;
      fg = Colors.white;
      border = palette.inkOutline.withValues(alpha: 0.75);
    } else if (isHinted) {
      bg = palette.arenaGold.withValues(alpha: 0.35);
      fg = palette.ink;
      border = palette.inkOutline;
    } else {
      bg = palette.tileEmpty;
      fg = palette.ink;
      border = palette.border;
    }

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
          scale: isActive ? 1.07 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(cellSize * 0.28),
              border: Border.all(
                color: border,
                width: (isActive || isHinted || solvedColor != null) ? 1.5 : 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: border.withValues(alpha: isActive ? 0.8 : 0.45),
                  offset: Offset(0, isActive ? 1.0 : 2.5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Text(
              letter,
              style: TextStyle(
                fontSize: (cellSize * 0.46).clamp(14.0, 24.0),
                fontWeight: FontWeight.w900,
                color: fg,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Helper to build a cell key matching [PlayerProgress.cellKey].
String matrixHintCellKey(int row, int col) => PlayerProgress.cellKey(row, col);
