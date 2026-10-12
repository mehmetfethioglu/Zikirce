import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/word_wheel/services/word_grid_generator.dart';

class WordSearchGridWidget extends StatefulWidget {
  final List<List<String>> gridMatrix;
  final List<GridCell> selectedCells;
  final Set<GridCell> hintCells;
  final String currentSelectedWord;
  final Function(List<GridCell> cells) onSelectionPathChanged;
  final VoidCallback onSelectionEnd;

  const WordSearchGridWidget({
    super.key,
    required this.gridMatrix,
    required this.selectedCells,
    this.hintCells = const {},
    required this.currentSelectedWord,
    required this.onSelectionPathChanged,
    required this.onSelectionEnd,
  });

  @override
  State<WordSearchGridWidget> createState() => _WordSearchGridWidgetState();
}

class _WordSearchGridWidgetState extends State<WordSearchGridWidget> {
  final GlobalKey _gridKey = GlobalKey();

  int? _startRow;
  int? _startCol;
  Offset? _startCenter;

  // 8 Discrete Directions: (dr, dc)
  static const List<List<int>> _directions = [
    [0, 1], // 0: East (0 deg)
    [1, 1], // 1: South-East (45 deg)
    [1, 0], // 2: South (90 deg)
    [1, -1], // 3: South-West (135 deg)
    [0, -1], // 4: West (180 deg)
    [-1, -1], // 5: North-West (-135 deg)
    [-1, 0], // 6: North (-90 deg)
    [-1, 1], // 7: North-East (-45 deg)
  ];

  void _onPointerDown(PointerDownEvent event) {
    final RenderBox? box =
        _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final localPos = box.globalToLocal(event.position);
    final rows = widget.gridMatrix.length;
    if (rows == 0) return;
    final cols = widget.gridMatrix[0].length;
    if (cols == 0) return;

    final cellWidth = box.size.width / cols;
    final cellHeight = box.size.height / rows;

    final col = (localPos.dx / cellWidth).floor().clamp(0, cols - 1);
    final row = (localPos.dy / cellHeight).floor().clamp(0, rows - 1);

    _startRow = row;
    _startCol = col;
    _startCenter = Offset((col + 0.5) * cellWidth, (row + 0.5) * cellHeight);

    final startCell = GridCell(
      row: row,
      col: col,
      letter: widget.gridMatrix[row][col],
    );

    widget.onSelectionPathChanged([startCell]);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_startRow == null || _startCol == null || _startCenter == null) return;

    final RenderBox? box =
        _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final localPos = box.globalToLocal(event.position);
    final rows = widget.gridMatrix.length;
    if (rows == 0) return;
    final cols = widget.gridMatrix[0].length;
    if (cols == 0) return;

    final cellWidth = box.size.width / cols;
    final cellHeight = box.size.height / rows;
    final cellSpan = min(cellWidth, cellHeight);

    final dx = localPos.dx - _startCenter!.dx;
    final dy = localPos.dy - _startCenter!.dy;
    final dist = sqrt(dx * dx + dy * dy);

    if (dist < cellSpan * 0.35) {
      // In center of start cell
      final startCell = GridCell(
        row: _startRow!,
        col: _startCol!,
        letter: widget.gridMatrix[_startRow!][_startCol!],
      );
      widget.onSelectionPathChanged([startCell]);
      return;
    }

    // Determine discrete angle among 8 directions
    final angle = atan2(dy, dx);
    final octant = (((angle / (pi / 4.0)).round() % 8) + 8) % 8;
    final dir = _directions[octant];
    final dr = dir[0];
    final dc = dir[1];

    // Compute step count along this straight ray
    final stepCount = (dist / cellSpan).round().clamp(0, max(rows, cols));

    final List<GridCell> path = [];
    for (int i = 0; i <= stepCount; i++) {
      final r = _startRow! + dr * i;
      final c = _startCol! + dc * i;

      if (r >= 0 && r < rows && c >= 0 && c < cols) {
        path.add(GridCell(
          row: r,
          col: c,
          letter: widget.gridMatrix[r][c],
        ));
      } else {
        break; // Stop at grid boundary
      }
    }

    if (path.isNotEmpty) {
      widget.onSelectionPathChanged(path);
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    _startRow = null;
    _startCol = null;
    _startCenter = null;
    widget.onSelectionEnd();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rows = widget.gridMatrix.length;
    final cols = rows > 0 ? widget.gridMatrix[0].length : 0;

    if (rows == 0 || cols == 0) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        // Selection preview bar (Compact 30px height)
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: widget.currentSelectedWord.isNotEmpty
                  ? AppColors.emeraldGreen
                  : AppColors.emeraldGreen.withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: widget.currentSelectedWord.isNotEmpty
                ? [
                    BoxShadow(
                      color: AppColors.emeraldGreen.withValues(alpha: 0.35),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            widget.currentSelectedWord.isEmpty
                ? "Harfleri Çapraz veya Düz Birleştir ✍️"
                : widget.currentSelectedWord,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 2.0,
              color: widget.currentSelectedWord.isEmpty
                  ? Colors.grey
                  : AppColors.emeraldGreen,
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Responsive Grid Area with Straight Ray Tracking
        Expanded(
          child: Container(
            key: _gridKey,
            padding: const EdgeInsets.all(4.0),
            decoration: BoxDecoration(
              color: (isDark ? AppColors.darkCard : AppColors.lightCard)
                  .withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.emeraldGreen.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Listener(
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUp,
              child: Stack(
                children: [
                  // Connecting path painter for straight-line ray
                  CustomPaint(
                    size: Size.infinite,
                    painter: _GridSnakePathPainter(
                      selectedCells: widget.selectedCells,
                      rows: rows,
                      cols: cols,
                    ),
                  ),

                  // Cells Grid
                  Column(
                    children: [
                      for (int r = 0; r < rows; r++)
                        Expanded(
                          child: Row(
                            children: [
                              for (int c = 0; c < cols; c++)
                                Expanded(
                                  child: _GridTile(
                                    letter: widget.gridMatrix[r][c],
                                    isSelected: widget.selectedCells.contains(
                                      GridCell(
                                        row: r,
                                        col: c,
                                        letter: widget.gridMatrix[r][c],
                                      ),
                                    ),
                                    isHint: widget.hintCells.contains(
                                      GridCell(
                                        row: r,
                                        col: c,
                                        letter: widget.gridMatrix[r][c],
                                      ),
                                    ),
                                    isDark: isDark,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GridTile extends StatelessWidget {
  final String letter;
  final bool isSelected;
  final bool isHint;
  final bool isDark;

  const _GridTile({
    required this.letter,
    required this.isSelected,
    required this.isHint,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(2.0),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.emeraldGreen
            : (isHint
                ? Colors.amber.shade700
                : (isDark
                    ? const Color(0xFF1E293B)
                    : AppColors.lightSurface)),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected
              ? Colors.white
              : (isHint
                  ? Colors.white
                  : AppColors.emeraldGreen.withValues(alpha: 0.25)),
          width: isSelected || isHint ? 2.0 : 1.0,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppColors.emeraldGreen.withValues(alpha: 0.6),
                  blurRadius: 6,
                ),
              ]
            : (isHint
                ? [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ]
                : null),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: Text(
            letter,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isSelected || isHint
                  ? Colors.white
                  : Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ),
    );
  }
}

class _GridSnakePathPainter extends CustomPainter {
  final List<GridCell> selectedCells;
  final int rows;
  final int cols;

  _GridSnakePathPainter({
    required this.selectedCells,
    required this.rows,
    required this.cols,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (selectedCells.length < 2) return;

    final cellWidth = size.width / cols;
    final cellHeight = size.height / rows;

    final paint = Paint()
      ..color = AppColors.emeraldGreen.withValues(alpha: 0.6)
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    for (int i = 0; i < selectedCells.length; i++) {
      final cell = selectedCells[i];
      final x = cell.col * cellWidth + cellWidth / 2;
      final y = cell.row * cellHeight + cellHeight / 2;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GridSnakePathPainter oldDelegate) {
    return oldDelegate.selectedCells != selectedCells;
  }
}
