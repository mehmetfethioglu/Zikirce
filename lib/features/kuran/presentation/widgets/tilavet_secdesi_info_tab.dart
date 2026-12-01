import 'package:flutter/material.dart';
import '../../data/tilavet_secdesi_data.dart';

class TilavetWhatIsTab extends StatelessWidget {
  final bool isDark;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldAccent;

  const TilavetWhatIsTab({
    super.key,
    required this.isDark,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.goldAccent,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        _TilavetPlainInfoCard(
          emoji: '📖 ',
          title: 'Tilâvet Secdesi Nedir?',
          body:
              'Tilâvet secdesi; Kur’ân-ı Kerîm’de secde emri veya secde edenlerden övgüyle bahsedilen 14 âyetten birinin okunması veya işitilmesi hâlinde yapılan secdedir.',
          fontSize: 14,
          isDark: isDark,
          cardBg: cardBg,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
        ),
        const SizedBox(height: 14),
        _TilavetPlainInfoCard(
          emoji: '⚖️ ',
          title: 'Fıkhî Hükmü',
          body: TilavetSecdesiData.fikhInfo,
          fontSize: 13.5,
          isDark: isDark,
          cardBg: cardBg,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
        ),
        const SizedBox(height: 14),
        _TilavetHadithCard(
          isDark: isDark,
          goldAccent: goldAccent,
          primaryTextColor: primaryTextColor,
        ),
      ],
    );
  }
}

class _TilavetPlainInfoCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String body;
  final double fontSize;
  final bool isDark;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _TilavetPlainInfoCard({
    required this.emoji,
    required this.title,
    required this.body,
    required this.fontSize,
    required this.isDark,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: TextStyle(
              fontSize: fontSize,
              color: secondaryTextColor,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _TilavetHadithCard extends StatelessWidget {
  final bool isDark;
  final Color goldAccent;
  final Color primaryTextColor;

  const _TilavetHadithCard({
    required this.isDark,
    required this.goldAccent,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: goldAccent.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: goldAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🌟 ', style: TextStyle(fontSize: 20)),
              Text(
                'Tilâvet Secdesinin Fazîleti',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: goldAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Resûlullâh (s.a.v.) şöyle buyurmuştur:\n\n'
            '«Âdemoğlu secde âyetini okuyup secde ettiği zaman şeytan ağlayarak uzaklaşır ve şöyle der: '
            '“Yazıklar olsun bana! Âdemoğluna secde etmesi emredildi, o secde etti ve cenneti kazandı. '
            'Bana da secde emredilmişti fakat ben isyan ettim ve ateşi hak ettim!”»',
            style: TextStyle(
              fontSize: 13.5,
              fontStyle: FontStyle.italic,
              color: primaryTextColor,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '(Müslim, Îmân 133)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: goldAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
