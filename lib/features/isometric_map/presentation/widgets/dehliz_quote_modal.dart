import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/isometric_map/providers/arcade_puzzle_provider.dart';

class DehlizQuoteModal extends ConsumerStatefulWidget {
  const DehlizQuoteModal({super.key});

  @override
  ConsumerState<DehlizQuoteModal> createState() => _DehlizQuoteModalState();
}

class _DehlizQuoteModalState extends ConsumerState<DehlizQuoteModal>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scaleAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final puzzleState = ref.watch(arcadePuzzleProvider);
    final puzzleNotifier = ref.read(arcadePuzzleProvider.notifier);

    return ScaleTransition(
      scale: _scaleAnim,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1E140B).withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFFFD54F),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFB300).withValues(alpha: 0.35),
                blurRadius: 20,
                spreadRadius: 4,
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header Badge: Dehliz Oturumu
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF8F00),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.fort, color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'KADİM DEHLİZ OTURUMU',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      puzzleNotifier.exitDehlizSession();
                    },
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Full Sentence Quote Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E1F11),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD7CCC8).withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.format_quote, color: Color(0xFFFFD54F), size: 28),
                    const SizedBox(height: 4),
                    Text(
                      puzzleState.currentSentence,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                        fontFamily: 'serif',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '— ${puzzleState.currentSentenceAuthor}',
                      style: const TextStyle(
                        color: Color(0xFFFFB300),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Sentence Word Chips Progress
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: puzzleState.sentenceWords.map((word) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: word.isSolved
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFF3E2723),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: word.isSolved
                            ? const Color(0xFF81C784)
                            : const Color(0xFF8D6E63),
                      ),
                    ),
                    child: Text(
                      word.isSolved ? word.text : '• ' * word.text.length,
                      style: TextStyle(
                        color: word.isSolved ? Colors.white : Colors.white54,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: word.isSolved ? 1.0 : 2.0,
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              // 9x9 Hexagonal Word Wheel Grid Selection Area
              Container(
                height: 230,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: 320,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(ArcadePuzzleNotifier.gridRows, (r) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(ArcadePuzzleNotifier.gridCols, (c) {
                              final tile = puzzleState.grid.isNotEmpty ? puzzleState.grid[r][c] : null;
                              if (tile == null || tile.letter.isEmpty) {
                                return const SizedBox(width: 32, height: 26);
                              }

                              final isSelected = tile.isSelected;
                              final isSolved = tile.isSolved;

                              return GestureDetector(
                                onTapDown: (_) => puzzleNotifier.selectTile(r, c),
                                onTapUp: (_) => puzzleNotifier.releaseSelection(),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  margin: const EdgeInsets.all(1.5),
                                  width: 32,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: isSolved
                                        ? const Color(0xFF4CAF50).withValues(alpha: 0.85)
                                        : isSelected
                                            ? const Color(0xFFFFB300)
                                            : const Color(0xFF4E342E),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF8D6E63),
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      tile.letter,
                                      style: TextStyle(
                                        color: isSelected || isSolved ? Colors.white : Colors.amber.shade100,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Selected Word Display & Info
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'SEÇİLİ: ${puzzleState.currentSelectedText}',
                    style: const TextStyle(
                      color: Color(0xFFFFD54F),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFF81D4FA), size: 18),
                      const SizedBox(width: 4),
                      Text(
                        'Hikmet Gücü +${8 + puzzleState.characterStats.lightRadiusLevel}',
                        style: const TextStyle(
                          color: Color(0xFF81D4FA),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
