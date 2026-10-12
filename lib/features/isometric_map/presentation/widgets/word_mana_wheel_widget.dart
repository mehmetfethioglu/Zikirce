import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lugat/core/services/audio_effects_service.dart';

class WordManaWheelWidget extends StatefulWidget {
  final Function(String word, String meaning, String quote) onWordSolved;

  const WordManaWheelWidget({
    super.key,
    required this.onWordSolved,
  });

  @override
  State<WordManaWheelWidget> createState() => _WordManaWheelWidgetState();
}

class _WordManaWheelWidgetState extends State<WordManaWheelWidget> {
  // Pre-configured word bank with deep quotes and meanings for TD learning
  final List<Map<String, String>> _wordBank = [
    {
      'word': 'FELSEFE',
      'meaning': 'Varlık, bilgi ve değer konularındaki temel zihinsel araştırma.',
      'quote': 'Sokrates: Sorgulanmamış yaşam yaşamaya değmez.',
    },
    {
      'word': 'BİLİM',
      'meaning': 'Evreni ve olguları deneysel yöntemlerle açıklama düzeni.',
      'quote': 'Einstein: Hayal gücü bilgiden daha önemlidir.',
    },
    {
      'word': 'HİKMET',
      'meaning': 'Eşyanın hakikatini bilip ona uygun doğru hareket etmek.',
      'quote': 'İbn-i Sina: Aletlerin en faydalısı zihin ve kalemdir.',
    },
    {
      'word': 'MİMARİ',
      'meaning': 'Yapıları estetik ve sağlamlıkla inşa etme sanatı.',
      'quote': 'Mimar Sinan: Çıraklık eserimde bile sağlamlıktan ödün vermedim.',
    },
    {
      'word': 'AKIL',
      'meaning': 'Düşünme, kavrama ve doğruyu yanlıştan ayırma yetisi.',
      'quote': 'Kadim Bilge: Akıl, karanlık gecede yol gösteren meşaledir.',
    },
    {
      'word': 'ŞİFA',
      'meaning': 'Hastalıktan kurtulup bedensel ve ruhsal sağlığa kavuşma.',
      'quote': 'İbn-i Sina: Bilim ve tıp, insanlığın hizmetindedir.',
    },
  ];

  int _currentWordIndex = 0;
  final List<int> _selectedIndices = [];
  String _currentDraft = '';
  Offset? _currentDragPos;

  Map<String, String> get _currentWordData => _wordBank[_currentWordIndex];
  String get _targetWord => _currentWordData['word']!;

  void _onPanStart(Offset localPos, Size size) {
    _updateSelection(localPos, size);
  }

  void _onPanUpdate(Offset localPos, Size size) {
    setState(() {
      _currentDragPos = localPos;
    });
    _updateSelection(localPos, size);
  }

  void _onPanEnd() {
    if (_currentDraft.isNotEmpty) {
      if (_currentDraft == _targetWord) {
        AudioEffectsService.playWordSolvedSound();
        widget.onWordSolved(
          _currentWordData['word']!,
          _currentWordData['meaning']!,
          _currentWordData['quote']!,
        );

        // Advance to next word
        setState(() {
          _currentWordIndex = (_currentWordIndex + 1) % _wordBank.length;
          _selectedIndices.clear();
          _currentDraft = '';
          _currentDragPos = null;
        });
      } else {
        AudioEffectsService.playTileSelectSound();
        setState(() {
          _selectedIndices.clear();
          _currentDraft = '';
          _currentDragPos = null;
        });
      }
    }
  }

  void _updateSelection(Offset localPos, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) * 0.35;
    final letters = _targetWord.split('');

    for (int i = 0; i < letters.length; i++) {
      final angle = (2 * pi / letters.length) * i - pi / 2;
      final nodePos = Offset(
        center.dx + radius * cos(angle),
        center.dy + radius * sin(angle),
      );

      if ((localPos - nodePos).distance < 28) {
        if (!_selectedIndices.contains(i)) {
          AudioEffectsService.playTileSelectSound();
          setState(() {
            _selectedIndices.add(i);
            _currentDraft = _selectedIndices.map((idx) => letters[idx]).join('');
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final letters = _targetWord.split('');

    return Container(
      height: 230,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.92),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border.all(color: const Color(0xFF334155), width: 1),
      ),
      child: Column(
        children: [
          // Current Word Draft Header
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.6)),
            ),
            child: Text(
              _currentDraft.isEmpty ? 'HARFLERİ BİRLEŞTİR' : _currentDraft,
              style: TextStyle(
                color: _currentDraft.isEmpty ? Colors.white38 : const Color(0xFFF59E0B),
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
              ),
            ),
          ),

          // Interactive Circular Wheel
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                final center = Offset(size.width / 2, size.height / 2);
                final radius = min(size.width, size.height) * 0.35;

                return GestureDetector(
                  onPanStart: (details) => _onPanStart(details.localPosition, size),
                  onPanUpdate: (details) => _onPanUpdate(details.localPosition, size),
                  onPanEnd: (_) => _onPanEnd(),
                  child: CustomPaint(
                    size: size,
                    painter: _WheelPainter(
                      letters: letters,
                      center: center,
                      radius: radius,
                      selectedIndices: _selectedIndices,
                      currentDragPos: _currentDragPos,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<String> letters;
  final Offset center;
  final double radius;
  final List<int> selectedIndices;
  final Offset? currentDragPos;

  _WheelPainter({
    required this.letters,
    required this.center,
    required this.radius,
    required this.selectedIndices,
    this.currentDragPos,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Outer Wheel Rim
    final rimPaint = Paint()
      ..color = const Color(0xFF334155).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius, rimPaint);

    // Selected Path Line
    if (selectedIndices.isNotEmpty) {
      final linePaint = Paint()
        ..color = const Color(0xFFF59E0B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;

      final path = Path();
      for (int i = 0; i < selectedIndices.length; i++) {
        final idx = selectedIndices[i];
        final angle = (2 * pi / letters.length) * idx - pi / 2;
        final pos = Offset(center.dx + radius * cos(angle), center.dy + radius * sin(angle));

        if (i == 0) {
          path.moveTo(pos.dx, pos.dy);
        } else {
          path.lineTo(pos.dx, pos.dy);
        }
      }

      if (currentDragPos != null) {
        path.lineTo(currentDragPos!.dx, currentDragPos!.dy);
      }
      canvas.drawPath(path, linePaint);
    }

    // Letter Nodes
    for (int i = 0; i < letters.length; i++) {
      final angle = (2 * pi / letters.length) * i - pi / 2;
      final nodePos = Offset(center.dx + radius * cos(angle), center.dy + radius * sin(angle));
      final isSelected = selectedIndices.contains(i);

      final nodeBgPaint = Paint()
        ..color = isSelected ? const Color(0xFFF59E0B) : const Color(0xFF1E293B)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(nodePos, 22, nodeBgPaint);

      final nodeBorderPaint = Paint()
        ..color = isSelected ? Colors.white : const Color(0xFF475569)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawCircle(nodePos, 22, nodeBorderPaint);

      TextPainter(
        text: TextSpan(
          text: letters[i],
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, Offset(nodePos.dx - 6, nodePos.dy - 11));
    }
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) => true;
}
