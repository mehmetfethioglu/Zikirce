import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/models/puzzle_level.dart';
import 'letter_matrix_tile.dart';

class LetterMatrixBoard extends StatefulWidget {
  const LetterMatrixBoard({
    super.key,
    required this.level,
    required this.foundWords,
    required this.hintedCells,
    required this.activePath,
    required this.hapticsEnabled,
    this.isComboHot = false,
    required this.onPathChanged,
    required this.onPathCommitted,
  });

  final PuzzleLevel level;
  final Set<String> foundWords;
  final Set<String> hintedCells;
  final List<(int, int)> activePath;
  final bool hapticsEnabled;
  final bool isComboHot;
  final void Function(List<(int, int)> path) onPathChanged;
  final VoidCallback onPathCommitted;

  @override
  State<LetterMatrixBoard> createState() => _LetterMatrixBoardState();
}

class _LetterMatrixBoardState extends State<LetterMatrixBoard> {
  (int, int)? _anchorCell;
  (int, int)? _tapAnchor;

  static const List<(int, int)> _compassDirs = [
    (0, 1),   // E (0 rad)
    (1, 1),   // SE (pi/4)
    (1, 0),   // S (pi/2)
    (1, -1),  // SW (3pi/4)
    (0, -1),  // W (pi)
    (-1, -1), // NW (-3pi/4)
    (-1, 0),  // N (-pi/2)
    (-1, 1),  // NE (-pi/4)
  ];

  static const List<Color> _wordPalette = [
    Color(0xFF3E8E7E), // İznik Zümrüt
    Color(0xFFE7A84E), // Kandil Altını
    Color(0xFFD96C2C), // Terracotta
    Color(0xFF52B788), // Canlı Zümrüt
    Color(0xFFF2C14E), // Parlak Kehribar
  ];

  @override
  Widget build(BuildContext context) {
    final rows = math.max(widget.level.rows, 1);
    final cols = math.max(widget.level.cols, 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxDim = math.max(rows, cols);
        final gap = maxDim >= 11 ? 3.5 : (maxDim >= 9 ? 4.5 : 5.5);
        const framePad = EdgeInsets.fromLTRB(8, 8, 8, 11);
        const maxBorder = 2.2;
        final maxOuterW = math.min(constraints.maxWidth, 440.0);
        final maxOuterH = math.min(constraints.maxHeight, 440.0);
        final innerMaxW = math.max(0.0, maxOuterW - framePad.horizontal - maxBorder * 2);
        final innerMaxH = math.max(0.0, maxOuterH - framePad.vertical - maxBorder * 2);
        final cellW = (innerMaxW - gap * (cols - 1)) / cols;
        final cellH = (innerMaxH - gap * (rows - 1)) / rows;
        final cellSize = math.min(cellW, cellH).clamp(1.0, 64.0);
        final boardW = cellSize * cols + gap * (cols - 1);
        final boardH = cellSize * rows + gap * (rows - 1);

        final (cellColorMap, solvedLines) = _computeSolvedColors();
        final activeSet = widget.activePath.toSet();

        return Semantics(
          container: true,
          label:
              'Harf matrisi: ${widget.foundWords.length} / ${widget.level.words.length} kelime bulundu',
          child: Center(
            child: _BoardGlassFrame(
              padding: framePad,
              isComboHot: widget.isComboHot,
              child: SizedBox(
                width: boardW,
                height: boardH,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTapUp(d.localPosition, rows, cols, cellSize, gap),
                  onPanStart: (d) => _onPanStart(d.localPosition, rows, cols, cellSize, gap),
                  onPanUpdate: (d) => _onPanUpdate(d.localPosition, rows, cols, cellSize, gap),
                  onPanEnd: (_) => _onPanEnd(),
                  onPanCancel: _onPanEnd,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                      child: CustomPaint(
                        painter: _MatrixRibbonPainter(
                          solvedLines: solvedLines,
                          activePath: widget.activePath,
                          cellSize: cellSize,
                          gap: gap,
                          activeColor: const Color(0xFFD96C2C),
                        ),
                      ),
                    ),
                    for (var r = 0; r < rows; r++)
                      for (var c = 0; c < cols; c++)
                        MatrixLetterTile(
                          row: r,
                          col: c,
                          letter: widget.level.letterAt(r, c),
                          cellSize: cellSize,
                          gap: gap,
                          solvedColor: cellColorMap[(r, c)],
                          isHinted: widget.hintedCells.contains(matrixHintCellKey(r, c)),
                          isActive: activeSet.contains((r, c)) || _tapAnchor == (r, c),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
        );
      },
    );
  }

  (Map<(int, int), Color>, List<(List<(int, int)>, Color)>) _computeSolvedColors() {
    final cellColorMap = <(int, int), Color>{};
    final solvedLines = <(List<(int, int)>, Color)>[];
    var colorIndex = 0;
    for (final w in widget.level.words) {
      if (widget.foundWords.contains(w.word)) {
        final wordColor = _wordPalette[colorIndex % _wordPalette.length];
        colorIndex += 1;
        final cells = w.cells;
        solvedLines.add((cells, wordColor));
        for (final c in cells) {
          cellColorMap.putIfAbsent(c, () => wordColor);
        }
      }
    }
    return (cellColorMap, solvedLines);
  }

  (int, int)? _hitCell(
    Offset pos,
    int rows,
    int cols,
    double cellSize,
    double gap,
  ) {
    final pitch = cellSize + gap;
    final c = (pos.dx / pitch).floor();
    final r = (pos.dy / pitch).floor();
    if (r < 0 || r >= rows || c < 0 || c >= cols) return null;
    return (r, c);
  }

  Offset _cellCenter(int r, int c, double cellSize, double gap) {
    final pitch = cellSize + gap;
    return Offset(c * pitch + cellSize / 2, r * pitch + cellSize / 2);
  }

  void _onTapUp(
    Offset localPos,
    int rows,
    int cols,
    double cellSize,
    double gap,
  ) {
    final hit = _hitCell(localPos, rows, cols, cellSize, gap);
    if (hit == null) return;

    final start = _tapAnchor;
    if (start == null) {
      setState(() => _tapAnchor = hit);
      if (widget.hapticsEnabled) HapticFeedback.selectionClick();
      widget.onPathChanged([hit]);
      return;
    }

    if (start == hit) {
      setState(() => _tapAnchor = null);
      widget.onPathChanged(const []);
      return;
    }

    final dr = hit.$1 - start.$1;
    final dc = hit.$2 - start.$2;
    final aligned = dr == 0 || dc == 0 || dr.abs() == dc.abs();
    if (!aligned) {
      setState(() => _tapAnchor = hit);
      if (widget.hapticsEnabled) HapticFeedback.selectionClick();
      widget.onPathChanged([hit]);
      return;
    }

    final stepR = dr.sign;
    final stepC = dc.sign;
    final steps = math.max(dr.abs(), dc.abs());
    final path = List<(int, int)>.generate(
      steps + 1,
      (k) => (start.$1 + k * stepR, start.$2 + k * stepC),
    );
    setState(() => _tapAnchor = null);
    if (widget.hapticsEnabled) HapticFeedback.selectionClick();
    widget.onPathChanged(path);
    widget.onPathCommitted();
  }

  void _onPanStart(
    Offset localPos,
    int rows,
    int cols,
    double cellSize,
    double gap,
  ) {
    final hit = _hitCell(localPos, rows, cols, cellSize, gap);
    if (hit == null) return;
    if (_tapAnchor != null) {
      setState(() => _tapAnchor = null);
    }
    _anchorCell = hit;
    if (widget.hapticsEnabled) HapticFeedback.selectionClick();
    widget.onPathChanged([hit]);
  }

  void _onPanUpdate(
    Offset localPos,
    int rows,
    int cols,
    double cellSize,
    double gap,
  ) {
    final anchor = _anchorCell;
    if (anchor == null) {
      _onPanStart(localPos, rows, cols, cellSize, gap);
      return;
    }

    final anchorCenter = _cellCenter(anchor.$1, anchor.$2, cellSize, gap);
    final delta = localPos - anchorCenter;
    final dist = delta.distance;
    final pitch = cellSize + gap;

    if (dist < pitch * 0.42) {
      if (widget.activePath.length != 1) {
        widget.onPathChanged([anchor]);
      }
      return;
    }

    var angle = math.atan2(delta.dy, delta.dx);
    if (angle < 0) angle += 2 * math.pi;
    final sector = ((angle + math.pi / 8) / (math.pi / 4)).floor() % 8;
    final (dr, dc) = _compassDirs[sector];

    final stepPitch = (dr != 0 && dc != 0) ? pitch * math.sqrt2 : pitch;
    final steps = (dist / stepPitch).round().clamp(0, math.max(rows, cols));

    final path = <(int, int)>[];
    for (var k = 0; k <= steps; k++) {
      final rr = anchor.$1 + k * dr;
      final cc = anchor.$2 + k * dc;
      if (rr < 0 || rr >= rows || cc < 0 || cc >= cols) break;
      path.add((rr, cc));
    }

    if (path.length != widget.activePath.length ||
        (path.isNotEmpty &&
            widget.activePath.isNotEmpty &&
            path.last != widget.activePath.last)) {
      if (widget.hapticsEnabled) {
        HapticFeedback.selectionClick();
      }
      widget.onPathChanged(path);
    }
  }

  void _onPanEnd() {
    _anchorCell = null;
    widget.onPathCommitted();
  }
}

class _MatrixRibbonPainter extends CustomPainter {
  const _MatrixRibbonPainter({
    required this.solvedLines,
    required this.activePath,
    required this.cellSize,
    required this.gap,
    required this.activeColor,
  });

  final List<(List<(int, int)>, Color)> solvedLines;
  final List<(int, int)> activePath;
  final double cellSize;
  final double gap;
  final Color activeColor;

  Offset _center((int, int) cell) {
    final pitch = cellSize + gap;
    return Offset(cell.$2 * pitch + cellSize / 2, cell.$1 * pitch + cellSize / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final (line, color) in solvedLines) {
      if (line.length < 2) continue;
      final solvedGlow = Paint()
        ..color = color.withValues(alpha: 0.36)
        ..strokeWidth = cellSize * 0.72
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
        ..style = PaintingStyle.stroke;
      final solvedCore = Paint()
        ..color = color.withValues(alpha: 0.42)
        ..strokeWidth = cellSize * 0.54
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final p1 = _center(line.first);
      final p2 = _center(line.last);
      canvas.drawLine(p1, p2, solvedGlow);
      canvas.drawLine(p1, p2, solvedCore);
    }

    if (activePath.length >= 2) {
      final activeGlow = Paint()
        ..color = activeColor.withValues(alpha: 0.55)
        ..strokeWidth = cellSize * 0.76
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
        ..style = PaintingStyle.stroke;
      final activeCore = Paint()
        ..color = Colors.white.withValues(alpha: 0.48)
        ..strokeWidth = cellSize * 0.48
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final p1 = _center(activePath.first);
      final p2 = _center(activePath.last);
      canvas.drawLine(p1, p2, activeGlow);
      canvas.drawLine(p1, p2, activeCore);
    }
  }

  @override
  bool shouldRepaint(covariant _MatrixRibbonPainter oldDelegate) {
    return !listEquals(oldDelegate.activePath, activePath) ||
        oldDelegate.solvedLines.length != solvedLines.length ||
        oldDelegate.cellSize != cellSize;
  }
}

class _BoardGlassFrame extends StatelessWidget {
  const _BoardGlassFrame({
    required this.padding,
    required this.isComboHot,
    required this.child,
  });

  final EdgeInsets padding;
  final bool isComboHot;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF1B363E).withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isComboHot
              ? const Color(0xFFE7A84E)
              : const Color(0xFFF6E2B3).withValues(alpha: 0.28),
          width: isComboHot ? 2.2 : 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: isComboHot
                ? const Color(0xFFE7A84E).withValues(alpha: 0.35)
                : const Color(0xFF0E1F24).withValues(alpha: 0.50),
            blurRadius: isComboHot ? 18 : 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}
