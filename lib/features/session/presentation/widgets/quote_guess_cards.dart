import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../state/session_state.dart';

class EditorialQuoteCard extends StatelessWidget {
  const EditorialQuoteCard({
    super.key,
    required this.quote,
    required this.blanks,
    required this.activeBlankIndex,
    required this.onTapBlank,
  });

  final PuzzleLevel quote;
  final List<QuoteBlankQuestion> blanks;
  final int activeBlankIndex;
  final void Function(int idx) onTapBlank;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final segments = quote.parseTemplateSegments();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF7),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFC4A56A),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
          BoxShadow(
            color: Color(0x380E1F24),
            offset: Offset(0, 10),
            blurRadius: 18,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontFamily: AppTheme.serifFamily,
                fontSize: 19,
                height: 1.6,
                color: Color(0xFF1B1917),
              ),
              children: [
                for (final seg in segments)
                  if (!seg.isPlaceholder)
                    TextSpan(text: seg.text)
                  else
                    _buildBlankSpan(palette, seg.wordIndex!),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            quote.source,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  InlineSpan _buildBlankSpan(AppPalette palette, int idx) {
    final blank = idx < blanks.length ? blanks[idx] : null;
    if (blank == null) return const TextSpan(text: ' ___ ');
    if (blank.solved) {
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: blank.revealedAfterMiss
                ? palette.warmSoft
                : palette.accentSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            blank.surface,
            style: TextStyle(
              fontFamily: AppTheme.serifFamily,
              fontSize: 18.5,
              fontWeight: FontWeight.w700,
              color: blank.revealedAfterMiss ? palette.warm : palette.accent,
            ),
          ),
        ),
      );
    }

    final isActive = idx == activeBlankIndex;
    final hint = blank.wasFoundOnBoard ? '${blank.display[0]}···' : '?';
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: GestureDetector(
        onTap: () => onTapBlank(idx),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: isActive ? palette.accent : palette.surfaceMuted,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isActive ? palette.accent : palette.border,
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Text(
            hint,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isActive ? Colors.white : palette.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class QuoteSolvedBanner extends StatelessWidget {
  const QuoteSolvedBanner({
    super.key,
    required this.quote,
    required this.isLast,
    required this.onShare,
    required this.onNext,
  });

  final PuzzleLevel quote;
  final bool isLast;
  final VoidCallback onShare;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B4540).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF3E8E7E), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x450E1F24),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: Color(0xFFF6E2B3),
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Vecize Tamamlandı',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFF6E2B3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: onShare,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFF6E2B3),
                  side: BorderSide(
                    color: const Color(0xFFF6E2B3).withValues(alpha: 0.55),
                  ),
                ),
                icon: const Icon(Icons.share_rounded, size: 17),
                label: const Text('Kart Oluştur'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF3E8E7E),
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(
                    isLast
                        ? Icons.emoji_events_rounded
                        : Icons.arrow_forward_rounded,
                    size: 18,
                  ),
                  label: Text(isLast ? 'Oturum Özeti' : 'Sonraki Vecize'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
