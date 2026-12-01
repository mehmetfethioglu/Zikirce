import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/widgets/tactile_game_button.dart';
import '../../../session/state/session_state.dart';

/// Clue & 2x2 3D option grid for the 2-minute Daily Single Quote ritual.
class DailyBlankPanel extends StatelessWidget {
  const DailyBlankPanel({
    super.key,
    required this.blank,
    required this.showClue,
    required this.onToggleClue,
    required this.onSelect,
  });

  final QuoteBlankQuestion blank;
  final bool showClue;
  final VoidCallback onToggleClue;
  final void Function(String key) onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1B363E).withValues(alpha: 0.84),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF6E2B3).withValues(alpha: 0.28),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    size: 16,
                    color: Color(0xFFE7A84E),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Lügat ipucu ile doğru kelimeyi seç',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFFFDF8),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onToggleClue,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFF6E2B3),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(showClue ? 'Gizle' : 'İpucunu Gör'),
                  ),
                ],
              ),
              if (showClue)
                Text(
                  blank.clue,
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.35,
          children: [
            for (final opt in blank.options)
              _DailyOptionButton(
                option: opt,
                isWrong: blank.wrongTriedKeys.contains(opt.wordKey),
                onTap: () => onSelect(opt.wordKey),
              ),
          ],
        ),
      ],
    );
  }
}

class _DailyOptionButton extends StatelessWidget {
  const _DailyOptionButton({
    required this.option,
    required this.isWrong,
    required this.onTap,
  });

  final QuoteBlankOption option;
  final bool isWrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isWrong ? null : onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isWrong
                ? const [Color(0xFF203D46), Color(0xFF162E35)]
                : const [Color(0xFFFFFDF8), Color(0xFFF6E2B3)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isWrong
                ? const Color(0xFFD96C2C).withValues(alpha: 0.45)
                : const Color(0xFFFFFDF8),
          ),
          boxShadow: isWrong
              ? null
              : const [
                  BoxShadow(
                    color: Color(0xFFC4A56A),
                    offset: Offset(0, 3.5),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Text(
          option.display,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            decoration: isWrong ? TextDecoration.lineThrough : null,
            color: isWrong
                ? const Color(0xFFF6E2B3).withValues(alpha: 0.45)
                : const Color(0xFF1B363E),
          ),
        ),
      ),
    );
  }
}

/// Spoiler-free emoji share summary card shown upon daily quote completion.
class DailyQuoteSummaryCard extends StatelessWidget {
  const DailyQuoteSummaryCard({
    super.key,
    required this.shareText,
    required this.onDone,
  });

  final String shareText;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B4540).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF3E8E7E), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Günün Ritüeli Tamamlandı! (+30 Akçe)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Color(0xFFF6E2B3),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF142B32),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              shareText,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: shareText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Spoiler\'sız skor kopyalandı!'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Kopyala'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      SharePlus.instance.share(ShareParams(text: shareText)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  icon: const Icon(Icons.share_rounded, size: 16),
                  label: const Text('Paylaş'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: const Color(0xFF3E8E7E),
            label: 'Lobiye Dön',
            onPressed: onDone,
          ),
        ],
      ),
    );
  }
}
