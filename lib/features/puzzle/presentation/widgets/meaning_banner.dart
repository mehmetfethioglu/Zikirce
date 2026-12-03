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
    this.onSpeakClue,
    this.onSpeakEcho,
    this.darkArena = false,
  });

  final PlacedWord? selectedWord;
  final bool isSolved;
  final int comboCount;
  final MeaningEcho? meaningEcho;
  final Set<String> savedWords;
  final void Function(String wordKey) onToggleSave;
  final VoidCallback? onOpenMeaning;
  final VoidCallback? onSpeakClue;
  final VoidCallback? onSpeakEcho;
  final bool darkArena;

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
              darkArena: widget.darkArena,
              onToggleSave: () => widget.onToggleSave(echo.wordKey),
              onSpeakEcho: widget.onSpeakEcho,
            )
          : _ClueCard(
              key: ValueKey('clue_${widget.selectedWord?.word ?? "none"}'),
              selectedWord: widget.selectedWord,
              isSolved: widget.isSolved,
              comboCount: widget.comboCount,
              palette: palette,
              darkArena: widget.darkArena,
              onTap: widget.isSolved ? widget.onOpenMeaning : null,
              onSpeakClue: widget.onSpeakClue,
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
    required this.darkArena,
    required this.onToggleSave,
    this.onSpeakEcho,
  });

  final MeaningEcho echo;
  final bool isSaved;
  final AppPalette palette;
  final bool darkArena;
  final VoidCallback onToggleSave;
  final VoidCallback? onSpeakEcho;

  @override
  Widget build(BuildContext context) {
    final bg = darkArena
        ? const Color(0xFF1B4540).withValues(alpha: 0.94)
        : palette.accentSoft;
    final borderColor = darkArena
        ? const Color(0xFF3E8E7E)
        : palette.accent.withValues(alpha: 0.45);
    final leadColor = darkArena ? const Color(0xFFF6E2B3) : palette.accent;
    final bodyColor = darkArena ? Colors.white : palette.ink;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: darkArena ? 1.4 : 1.0),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, size: 18, color: leadColor),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: TextStyle(
                  fontSize: 13,
                  color: bodyColor,
                  height: 1.35,
                ),
                children: [
                  TextSpan(
                    text: '${echo.display} — ',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: leadColor,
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
                color: darkArena
                    ? const Color(0xFFE7A84E).withValues(alpha: 0.24)
                    : palette.warmSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                echo.bonusLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: darkArena ? const Color(0xFFF6E2B3) : palette.warm,
                ),
              ),
            ),
          ],
          if (onSpeakEcho != null)
            IconButton(
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              padding: EdgeInsets.zero,
              tooltip: 'Kelimeyi dinle',
              onPressed: onSpeakEcho,
              icon: Icon(Icons.volume_up_rounded, size: 18, color: leadColor),
            ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: EdgeInsets.zero,
            tooltip: isSaved ? 'Kayıttan çıkar' : 'Kaydet',
            onPressed: onToggleSave,
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
              size: 18,
              color: leadColor,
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
    required this.darkArena,
    this.onTap,
    this.onSpeakClue,
  });

  final PlacedWord? selectedWord;
  final bool isSolved;
  final int comboCount;
  final AppPalette palette;
  final bool darkArena;
  final VoidCallback? onTap;
  final VoidCallback? onSpeakClue;

  @override
  Widget build(BuildContext context) {
    final text = selectedWord == null
        ? 'Anlam ipucu için alttaki kelimelere dokunun'
        : '${selectedWord!.word.length} harf • ${selectedWord!.clue}';
    final bg = darkArena
        ? const Color(0xFF1B363E).withValues(alpha: 0.84)
        : palette.surface;
    final borderColor = darkArena
        ? const Color(0xFFF6E2B3).withValues(alpha: 0.28)
        : palette.inkOutline;
    final iconColor = darkArena
        ? (selectedWord == null
            ? const Color(0xFFF6E2B3).withValues(alpha: 0.65)
            : const Color(0xFFE7A84E))
        : (selectedWord == null ? palette.inkMuted : palette.accent);
    final textColor = darkArena
        ? (selectedWord == null
            ? const Color(0xFFF6E2B3).withValues(alpha: 0.78)
            : const Color(0xFFFFFDF8))
        : (selectedWord == null ? palette.inkMuted : palette.ink);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: darkArena ? 1.3 : 1.4),
          boxShadow: [
            BoxShadow(
              color: (darkArena ? const Color(0xFF0E1F24) : palette.inkOutline)
                  .withValues(alpha: darkArena ? 0.45 : 0.2),
              offset: const Offset(0, 2),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.explore_outlined, size: 17, color: iconColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      selectedWord == null ? FontWeight.w500 : FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            if (comboCount >= 2) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: darkArena
                      ? const Color(0xFFE7A84E).withValues(alpha: 0.24)
                      : palette.warmSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${comboCount}x Akış',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: darkArena ? const Color(0xFFF6E2B3) : palette.warm,
                  ),
                ),
              ),
            ] else if (isSolved) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.menu_book_rounded,
                size: 16,
                color: darkArena ? const Color(0xFF7BE0C3) : palette.accent,
              ),
            ],
            if (onSpeakClue != null && selectedWord != null) ...[
              const SizedBox(width: 4),
              IconButton(
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
                tooltip: 'Anlamı dinle',
                onPressed: onSpeakClue,
                icon: Icon(
                  Icons.volume_up_rounded,
                  size: 18,
                  color: iconColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
