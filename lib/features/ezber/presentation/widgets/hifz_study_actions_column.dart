import 'package:flutter/material.dart';

/// 3 sade çalışma kartı: Kelime Takipli Dinleme, Pekiştirme Talimi, Hata Defteri.
class HifzStudyActionsColumn extends StatelessWidget {
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final int mistakeCount;
  final VoidCallback onOpenAudioListening;
  final VoidCallback onOpenTalimSheet;
  final VoidCallback onOpenMistakeNotebook;

  const HifzStudyActionsColumn({
    super.key,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.mistakeCount,
    required this.onOpenAudioListening,
    required this.onOpenTalimSheet,
    required this.onOpenMistakeNotebook,
  });

  @override
  Widget build(BuildContext context) {
    final hasMistakes = mistakeCount > 0;
    const mistakeAmber = Color(0xFFD97706);

    return Column(
      children: [
        _StudyActionTile(
          emoji: '🎧',
          title: 'Kelime Takipli Dinleme',
          subtitle: 'Sayfa, Sûre, Cüz ve Aşr dinle',
          accent: const Color(0xFF0D9488),
          cardBg: cardBg,
          borderColor: borderStroke,
          primaryText: primaryTextColor,
          secondaryText: secondaryTextColor,
          onTap: onOpenAudioListening,
        ),
        const SizedBox(height: 10),
        _StudyActionTile(
          emoji: '✍️',
          title: 'Pekiştirme Talimi',
          subtitle: 'Bulmaca, Boşluk, Sonraki Ayet, Tilavet',
          accent: const Color(0xFFF59E0B),
          cardBg: cardBg,
          borderColor: borderStroke,
          primaryText: primaryTextColor,
          secondaryText: secondaryTextColor,
          onTap: onOpenTalimSheet,
        ),
        const SizedBox(height: 10),
        _StudyActionTile(
          emoji: '📒',
          title: 'Hata Defteri',
          subtitle: hasMistakes
              ? '$mistakeCount kayıtlı hata tekrarı bekliyor'
              : 'Tekrar gerektiren hata kaydı yok',
          accent: hasMistakes ? mistakeAmber : accentColor,
          cardBg: cardBg,
          borderColor:
              hasMistakes ? mistakeAmber.withValues(alpha: 0.65) : borderStroke,
          primaryText: primaryTextColor,
          secondaryText: secondaryTextColor,
          badgeText: hasMistakes ? '$mistakeCount' : null,
          onTap: onOpenMistakeNotebook,
        ),
      ],
    );
  }
}

class _StudyActionTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color accent;
  final Color cardBg;
  final Color borderColor;
  final Color primaryText;
  final Color secondaryText;
  final String? badgeText;
  final VoidCallback onTap;

  const _StudyActionTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.cardBg,
    required this.borderColor,
    required this.primaryText,
    required this.secondaryText,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: secondaryText),
                    ),
                  ],
                ),
              ),
              if (badgeText != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Icon(Icons.chevron_right_rounded, color: secondaryText, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
