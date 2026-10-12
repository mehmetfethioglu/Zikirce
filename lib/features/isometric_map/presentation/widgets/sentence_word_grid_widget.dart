import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lugat/core/services/audio_effects_service.dart';
import 'package:lugat/features/word_wheel/services/word_grid_generator.dart';

class SentenceWordGridWidget extends StatefulWidget {
  final Function(String word, String meaning, String quote) onWordSolved;
  final VoidCallback? onSentenceCompleted;

  const SentenceWordGridWidget({
    super.key,
    required this.onWordSolved,
    this.onSentenceCompleted,
  });

  @override
  State<SentenceWordGridWidget> createState() => _SentenceWordGridWidgetState();
}

class _SentenceWordGridWidgetState extends State<SentenceWordGridWidget> {
  final List<Map<String, dynamic>> _sentenceBank = [
    {
      'sentence': 'İLMİN KAPISI ŞÜPHE İLE AÇILIR',
      'words': ['İLMİN', 'KAPISI', 'ŞÜPHE', 'AÇILIR'],
      'meaning': 'Varlık, bilgi ve değer konularındaki temel zihinsel araştırma.',
      'quote': 'Sokrates: Sorgulanmamış yaşam yaşamaya değmez.',
    },
    {
      'sentence': 'BİLGİ EN BÜYÜK GÜÇTÜR VE REHBERDİR',
      'words': ['BİLGİ', 'GÜÇTÜR', 'HİKMET', 'REHBER'],
      'meaning': 'Evreni ve olguları deneysel yöntemlerle açıklama düzeni.',
      'quote': 'Einstein: Hayal gücü bilgiden daha önemlidir.',
    },
    {
      'sentence': 'AKIL KARANLIK GECEDE IŞILDAYAN MEŞALEDİR',
      'words': ['AKIL', 'KARANLIK', 'MEŞALE', 'ŞİFA'],
      'meaning': 'Eşyanın hakikatini bilip ona uygun doğru hareket etmek.',
      'quote': 'İbn-i Sina: Aletlerin en faydalısı zihin ve kalemdir.',
    },
    {
      'sentence': 'MİMARİ ZARAFET VE SAĞLAMLIK SANATIDIR',
      'words': ['MİMARİ', 'ZARAFET', 'SAĞLAM', 'SANAT'],
      'meaning': 'Yapıları estetik ve sağlamlıkla inşa etme sanatı.',
      'quote': 'Mimar Sinan: Çıraklık eserimde bile sağlamlıktan ödün vermedim.',
    },
  ];

  int _currentSentenceIndex = 0;
  late List<List<String>> _gridMatrix;
  final Set<String> _solvedWords = {};
  final List<GridPoint> _selectedPoints = [];
  String _currentDraft = '';

  Map<String, dynamic> get _currentData => _sentenceBank[_currentSentenceIndex];
  List<String> get _targetWords => List<String>.from(_currentData['words']);

  @override
  void initState() {
    super.initState();
    _loadCurrentSentenceGrid();
  }

  void _loadCurrentSentenceGrid() {
    _solvedWords.clear();
    _selectedPoints.clear();
    _currentDraft = '';
    _gridMatrix = WordGridGenerator.generate10x7Grid(words: _targetWords);
  }

  void _onPanStart(Offset localPos, Size size) {
    _selectedPoints.clear();
    _currentDraft = '';
    _processLocalTouch(localPos, size);
  }

  void _onPanUpdate(Offset localPos, Size size) {
    _processLocalTouch(localPos, size);
  }

  void _processLocalTouch(Offset localPos, Size size) {
    const rows = 7;
    const cols = 10;

    final cellWidth = size.width / cols;
    final cellHeight = size.height / rows;

    if (localPos.dx < 0 || localPos.dx >= size.width || localPos.dy < 0 || localPos.dy >= size.height) {
      return;
    }

    final c = (localPos.dx / cellWidth).floor().clamp(0, cols - 1);
    final r = (localPos.dy / cellHeight).floor().clamp(0, rows - 1);

    final pt = GridPoint(r, c);

    if (_selectedPoints.isEmpty) {
      HapticFeedback.selectionClick();
      AudioEffectsService.playTileSelectSound();
      setState(() {
        _selectedPoints.add(pt);
        _currentDraft = _gridMatrix[r][c];
      });
    } else {
      final last = _selectedPoints.last;
      // Allow orthogonal or diagonal adjacent cells
      if (last != pt && (last.row - r).abs() <= 1 && (last.col - c).abs() <= 1) {
        if (!_selectedPoints.contains(pt)) {
          HapticFeedback.selectionClick();
          AudioEffectsService.playTileSelectSound();
          setState(() {
            _selectedPoints.add(pt);
            _currentDraft += _gridMatrix[r][c];
          });
        } else if (_selectedPoints.length > 1 && _selectedPoints[_selectedPoints.length - 2] == pt) {
          // Backtrack
          HapticFeedback.lightImpact();
          setState(() {
            _selectedPoints.removeLast();
            _currentDraft = _selectedPoints.map((p) => _gridMatrix[p.row][p.col]).join();
          });
        }
      }
    }
  }

  void _onPanEnd() {
    if (_currentDraft.isNotEmpty) {
      final upperDraft = _currentDraft.toUpperCase();

      String? matchedWord;
      for (final w in _targetWords) {
        if (w == upperDraft && !_solvedWords.contains(w)) {
          matchedWord = w;
          break;
        }
      }

      if (matchedWord != null) {
        HapticFeedback.mediumImpact();
        AudioEffectsService.playWordSolvedSound();
        setState(() {
          _solvedWords.add(matchedWord!);
        });

        widget.onWordSolved(
          matchedWord,
          _currentData['meaning'],
          _currentData['quote'],
        );

        if (_solvedWords.length >= _targetWords.length) {
          widget.onSentenceCompleted?.call();
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted) {
              setState(() {
                _currentSentenceIndex = (_currentSentenceIndex + 1) % _sentenceBank.length;
                _loadCurrentSentenceGrid();
              });
            }
          });
        }
      } else {
        AudioEffectsService.playTileSelectSound();
      }
    }

    setState(() {
      _selectedPoints.clear();
      _currentDraft = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final sentenceStr = _currentData['sentence'] as String;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.8),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Compact Parşömen Cümle & Taslak Başlığı (Fixed Height 60)
          Container(
            width: double.infinity,
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2E1065), Color(0xFF0F172A)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Row: Sentence title OR Current Draft when active
                if (_currentDraft.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFF59E0B)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '✨ $_currentDraft',
                      style: const TextStyle(
                        color: Color(0xFF451A03),
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                      ),
                    ),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('📜 ', style: TextStyle(fontSize: 12)),
                      Flexible(
                        child: Text(
                          sentenceStr,
                          style: const TextStyle(
                            color: Color(0xFFFFE082),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                // Bottom Row: Target word slots
                Wrap(
                  spacing: 5,
                  runSpacing: 2,
                  alignment: WrapAlignment.center,
                  children: _targetWords.map((word) {
                    final isSolved = _solvedWords.contains(word);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: isSolved
                            ? const LinearGradient(
                                colors: [Color(0xFF10B981), Color(0xFF047857)],
                              )
                            : const LinearGradient(
                                colors: [Colors.black45, Colors.black87],
                              ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSolved ? const Color(0xFF6EE7B7) : const Color(0xFF475569),
                          width: isSolved ? 1.5 : 1.0,
                        ),
                      ),
                      child: Text(
                        isSolved ? word : '•' * word.length,
                        style: TextStyle(
                          color: isSolved ? Colors.white : Colors.white60,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: isSolved ? 1.0 : 1.8,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // 2. 10x7 Kadim Büyü Rün Masası (LayoutBuilder & Direct Local Coordinates)
          AspectRatio(
            aspectRatio: 10 / 7,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155), width: 1.5),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (details) => _onPanStart(details.localPosition, size),
                    onPanUpdate: (details) => _onPanUpdate(details.localPosition, size),
                    onPanEnd: (_) => _onPanEnd(),
                    onPanCancel: () => _onPanEnd(),
                    child: CustomPaint(
                      size: size,
                      painter: _KingShotRunicGridPainter(
                        matrix: _gridMatrix,
                        selectedPoints: _selectedPoints,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GridPoint {
  final int row;
  final int col;
  const GridPoint(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPoint && runtimeType == other.runtimeType && row == other.row && col == other.col;

  @override
  int get hashCode => row.hashCode ^ col.hashCode;
}

class _KingShotRunicGridPainter extends CustomPainter {
  final List<List<String>> matrix;
  final List<GridPoint> selectedPoints;

  _KingShotRunicGridPainter({
    required this.matrix,
    required this.selectedPoints,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const rows = 7;
    const cols = 10;

    final cellW = size.width / cols;
    final cellH = size.height / rows;

    // Glowing Rune Connection Beam
    if (selectedPoints.length > 1) {
      final glowLinePaint = Paint()
        ..color = const Color(0xFFFFD700).withValues(alpha: 0.6)
        ..strokeWidth = 10.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      final linePaint = Paint()
        ..color = const Color(0xFFFFE082)
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path();
      for (int i = 0; i < selectedPoints.length; i++) {
        final p = selectedPoints[i];
        final cx = p.col * cellW + cellW / 2;
        final cy = p.row * cellH + cellH / 2;
        if (i == 0) {
          path.moveTo(cx, cy);
        } else {
          path.lineTo(cx, cy);
        }
      }
      canvas.drawPath(path, glowLinePaint);
      canvas.drawPath(path, linePaint);
    }

    // 10x7 Tactile 3D Runic Letter Tiles
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final isSelected = selectedPoints.contains(GridPoint(r, c));

        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            c * cellW + 1.5,
            r * cellH + 1.5,
            cellW - 3,
            cellH - 3,
          ),
          const Radius.circular(7),
        );

        if (isSelected) {
          // Selected Gold Runic Flare
          final goldShader = LinearGradient(
            colors: [const Color(0xFFFFD54F), const Color(0xFFF59E0B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(rect.outerRect);

          canvas.drawRRect(rect, Paint()..shader = goldShader);
          canvas.drawRRect(
            rect,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2,
          );
        } else {
          // Standard Slate Rune Tile with Subtle 3D Top Bevel
          final slateShader = LinearGradient(
            colors: [const Color(0xFF334155), const Color(0xFF1E293B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(rect.outerRect);

          canvas.drawRRect(rect, Paint()..shader = slateShader);
          canvas.drawRRect(
            rect,
            Paint()
              ..color = const Color(0xFF475569)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
        }

        // Letter Text
        final text = matrix[r][c];
        final textPainter = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              color: isSelected ? const Color(0xFF451A03) : Colors.white,
              fontSize: 14.0,
              fontWeight: FontWeight.w900,
              shadows: isSelected
                  ? [const Shadow(color: Colors.white70, blurRadius: 2)]
                  : [const Shadow(color: Colors.black, blurRadius: 2)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final textOffset = Offset(
          c * cellW + (cellW - textPainter.width) / 2,
          r * cellH + (cellH - textPainter.height) / 2,
        );
        textPainter.paint(canvas, textOffset);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KingShotRunicGridPainter oldDelegate) => true;
}
