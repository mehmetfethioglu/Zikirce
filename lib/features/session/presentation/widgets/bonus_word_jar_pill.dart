import 'package:flutter/material.dart';

import '../../../progress/state/retention_engine.dart';

/// Luminous bonus-word jar pill filling toward a +25 Akçe burst every 5 words.
class BonusWordJarPill extends StatelessWidget {
  const BonusWordJarPill({
    super.key,
    required this.progressJarCount,
    required this.sessionBonusCount,
  });

  final int progressJarCount;
  final int sessionBonusCount;

  @override
  Widget build(BuildContext context) {
    final total = progressJarCount + sessionBonusCount;
    final filled = total % RetentionEngine.bonusJarCapacity;
    final bursts = total ~/ RetentionEngine.bonusJarCapacity;

    return Tooltip(
      message: 'Bonus Kelime Kumbarası: Her 5 kelimede +25 Akçe',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1B363E).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: const Color(0xFFE7A84E).withValues(alpha: 0.72),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.savings_rounded,
              size: 14,
              color: Color(0xFFF6E2B3),
            ),
            const SizedBox(width: 4),
            Text(
              bursts > 0 ? '$filled/5 (+${bursts * 25})' : '$filled/5',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Color(0xFFF6E2B3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
