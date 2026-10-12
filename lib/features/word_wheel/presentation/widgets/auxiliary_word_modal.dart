import 'package:flutter/material.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';

class AuxiliaryWordModal extends StatefulWidget {
  final SentenceWord word;
  final bool Function(String guess) onGuessSubmitted;
  final VoidCallback onClose;

  const AuxiliaryWordModal({
    super.key,
    required this.word,
    required this.onGuessSubmitted,
    required this.onClose,
  });

  @override
  State<AuxiliaryWordModal> createState() => _AuxiliaryWordModalState();
}

class _AuxiliaryWordModalState extends State<AuxiliaryWordModal> {
  final List<String> _enteredLetters = [];
  bool _hasError = false;

  static const String _keyboardLetters = "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ";

  void _onLetterTap(String letter) {
    if (_enteredLetters.length < widget.word.text.length) {
      setState(() {
        _enteredLetters.add(letter);
        _hasError = false;
      });
    }
  }

  void _onBackspace() {
    if (_enteredLetters.isNotEmpty) {
      setState(() {
        _enteredLetters.removeLast();
        _hasError = false;
      });
    }
  }

  void _onSubmit() {
    final guess = _enteredLetters.join();
    if (guess.length != widget.word.text.length) return;

    final isCorrect = widget.onGuessSubmitted(guess);
    if (!isCorrect) {
      setState(() {
        _hasError = true;
      });
    } else {
      widget.onClose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.lightbulb, color: Colors.amber, size: 22),
                  SizedBox(width: 8),
                  Text(
                    "Bağlaç / Yardımcı Kelime Tahmini",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: widget.onClose,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Word slots preview
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < widget.word.text.length; i++)
                Container(
                  width: 44,
                  height: 52,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: _hasError
                        ? Colors.red.shade900.withValues(alpha: 0.3)
                        : (i < _enteredLetters.length
                            ? AppColors.emeraldGreen.withValues(alpha: 0.2)
                            : (isDark
                                ? Colors.grey.shade900
                                : Colors.grey.shade200)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _hasError
                          ? Colors.red
                          : (i < _enteredLetters.length
                              ? AppColors.emeraldGreen
                              : Colors.grey.withValues(alpha: 0.4)),
                      width: 2.0,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    i < _enteredLetters.length ? _enteredLetters[i] : "",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.emeraldGreen,
                    ),
                  ),
                ),
            ],
          ),

          if (_hasError) ...[
            const SizedBox(height: 8),
            const Text(
              "Hatalı kelime! Tekrar deneyin.",
              style: TextStyle(color: Colors.red, fontSize: 13),
            ),
          ],

          const SizedBox(height: 24),

          // On-screen Letter Picker Keyboard
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (int i = 0; i < _keyboardLetters.length; i++)
                GestureDetector(
                  onTap: () => _onLetterTap(_keyboardLetters[i]),
                  child: Container(
                    width: 38,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey.shade800
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _keyboardLetters[i],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: _onBackspace,
                child: Container(
                  width: 48,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.red.shade800.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.backspace_outlined,
                      color: Colors.white, size: 18),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.emeraldGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _onSubmit,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text(
                "Tahmini Onayla",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
