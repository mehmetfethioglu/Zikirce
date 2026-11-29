import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../session/state/hunt_feedback_models.dart';

/// Displays the active word's clue ("Anlam Pusulası") or flashes a 2.5s
/// "Anlam Yankısı" card immediately after solving a word.
class MeaningBanner extends StatefulWidget {
  const MeaningBanner({
    super.key,
    required this.selectedWord,
    required this.isSolved,
    required this.comboCount,
    required this.meaningEcho,
    required this.savedWords,
    required this.onToggleSave,
    this.onOpenMeaning,
  });

  final PlacedWord? selectedWord;
  final bool isSolved;
  final int comboCount;
  final MeaningEcho? meaningEcho;
  final Set<String> savedWords;
  final void Function(String wordKey) onToggleSave;
  final VoidCallback? onOpenMeaning;

  @override
  State<MeaningBanner> createState() => _MeaningBannerState();
}

class _MeaningBannerState extends State<MeaningBanner> {
  Timer? _echoTimer;
  MeaningEcho? _visibleEcho;

  @override
  void didUpdateWidget(covariant MeaningBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.meaningEcho;
    if (incoming != null && incoming.nonce != oldWidget.meaningEcho?.nonce) {
      _visibleEcho = incoming;
      _echoTimer?.cancel();
      _echoTimer = Timer(const Duration(milliseconds: 2500), () {
        if (!mounted) return;
        setState(() => _visibleEcho = null);
      });
    } else if (incoming == null && oldWidget.meaningEcho != null) {
      _echoTimer?.cancel();
      _visibleEcho = null;
    }
  }

  @override
  void dispose() {
    _echoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final echo = _visibleEcho;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: echo != null
          ? _EchoCard(
              key: ValueKey('echo_${echo.nonce}'),
              echo: echo,
              isSaved: widget.savedWords.contains(echo.wordKey),
              palette: palette,
              onToggleSave: () => widget.onToggleSave(echo.wordKey),
            )
          : _ClueCard(
              key: ValueKey('clue_${widget.selectedWord?.word ?? "none"}'),
              selectedWord: widget.selectedWord,
              isSolved: widget.isSolved,
              comboCount: widget.comboCount,
              palette: palette,
              onTap: widget.isSolved ? widget.onOpenMeaning : null,
            ),
    );
  }
}

class _EchoCard extends StatelessWidget {
  const _EchoCard({
    super.key,
    required this.echo,
    required this.isSaved,
    required this.palette,
    required this.onToggleSave,
  });

  final MeaningEcho echo;
  final bool isSaved;
  final AppPalette palette;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.accentSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, size: 18, color: palette.accent),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: TextStyle(
                  fontSize: 13,
                  color: palette.ink,
                  height: 1.35,
                ),
                children: [
                  TextSpan(
                    text: '${echo.display} — ',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
                  ),
                  TextSpan(text: echo.clue),
                ],
              ),
            ),
          ),
          if (echo.bonusLabel.isNotEmpty) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: palette.warmSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                echo.bonusLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: palette.warm,
                ),
              ),
            ),
          ],
          IconButton(
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: EdgeInsets.zero,
            tooltip: isSaved ? 'Kayıttan çıkar' : 'Kaydet',
            onPressed: onToggleSave,
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
              size: 18,
              color: palette.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClueCard extends StatelessWidget {
  const _ClueCard({
    super.key,
    required this.selectedWord,
    required this.isSolved,
    required this.comboCount,
    required this.palette,
    this.onTap,
  });

  final PlacedWord? selectedWord;
  final bool isSolved;
  final int comboCount;
  final AppPalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = selectedWord == null
        ? 'Anlam ipucu için yukarıdaki boşluklara dokunun'
        : '${selectedWord!.word.length} harf • ${selectedWord!.clue}';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.inkOutline, width: 1.4),
          boxShadow: [
            BoxShadow(
              color: palette.inkOutline.withValues(alpha: 0.2),
              offset: const Offset(0, 2),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.explore_outlined,
              size: 17,
              color: selectedWord == null ? palette.inkMuted : palette.accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      selectedWord == null ? FontWeight.w400 : FontWeight.w500,
                  color: selectedWord == null ? palette.inkMuted : palette.ink,
                ),
              ),
            ),
            if (comboCount >= 2) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.warmSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${comboCount}x Akış',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: palette.warm,
                  ),
                ),
              ),
            ] else if (isSolved) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.menu_book_rounded,
                size: 16,
                color: palette.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
