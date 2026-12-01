import 'package:flutter/material.dart';

class MemorizationStatsPillsRow extends StatelessWidget {
  final int hamCount;
  final int pismisCount;
  final int hasCount;
  final bool isDark;

  const MemorizationStatsPillsRow({
    super.key,
    required this.hamCount,
    required this.pismisCount,
    required this.hasCount,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: MemorizationStatPill(
            label: '🔴 Ham',
            count: hamCount,
            color: const Color(0xFFD32F2F),
            bg: isDark ? const Color(0xFF422222) : const Color(0xFFFFEBEE),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MemorizationStatPill(
            label: '🟡 Pişmiş',
            count: pismisCount,
            color: const Color(0xFFD97706),
            bg: isDark ? const Color(0xFF423E22) : const Color(0xFFFFFDE7),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MemorizationStatPill(
            label: '🟢 Has',
            count: hasCount,
            color: const Color(0xFF2E7D32),
            bg: isDark ? const Color(0xFF224222) : const Color(0xFFE8F5E9),
          ),
        ),
      ],
    );
  }
}

class MemorizationStatPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color bg;

  const MemorizationStatPill({
    super.key,
    required this.label,
    required this.count,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class MemorizationMuderrisBanner extends StatelessWidget {
  final bool isDark;
  final Color borderStroke;
  final Color accentColor;
  final Color primaryTextColor;

  const MemorizationMuderrisBanner({
    super.key,
    required this.isDark,
    required this.borderStroke,
    required this.accentColor,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF33291F) : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Unvanınız: Taleb-i Ulûm',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF241E18)
                      : const Color(0xFFFFF8E7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '🛡️ Asgarî Vird',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB25E00),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '“Rahleyi kur, zihnini pak eyle Hâfız namzedi.”',
            style: TextStyle(
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
              color: primaryTextColor,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class MemorizationDailyVazifeCard extends StatelessWidget {
  final int manualSelectedPage;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final void Function(String modeKey, int pageNumber) onStartMode;

  const MemorizationDailyVazifeCard({
    super.key,
    required this.manualSelectedPage,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onStartMode,
  });

  @override
  Widget build(BuildContext context) {
    final nearPage = manualSelectedPage > 1 ? manualSelectedPage - 1 : 1;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bugünün Osmanlı Usulü Dersleri',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: primaryTextColor,
            ),
          ),
          const SizedBox(height: 12),
          MemorizationVazifeRow(
            iconEmoji: '🔴',
            title: 'Yeni Ders (Ham)',
            subtitle: 'Sayfa $manualSelectedPage',
            btnText: 'Dersi Çalış',
            btnColor: const Color(0xFF10B981),
            onTap: () => onStartMode('Talim', manualSelectedPage),
            primaryText: primaryTextColor,
            secondaryText: secondaryTextColor,
          ),
          Divider(height: 20, color: borderStroke),
          MemorizationVazifeRow(
            iconEmoji: '🟡',
            title: 'Yakın Tekrar (Pişmiş)',
            subtitle: 'Son 5 Sayfa',
            btnText: 'Tekrar Et',
            btnColor: const Color(0xFFF59E0B),
            onTap: () => onStartMode('Bosluk', nearPage),
            primaryText: primaryTextColor,
            secondaryText: secondaryTextColor,
          ),
          Divider(height: 20, color: borderStroke),
          MemorizationVazifeRow(
            iconEmoji: '🟢',
            title: 'Uzak Tekrar (Haslar)',
            subtitle: 'Cüz Virdi',
            btnText: 'Muhafaza Et',
            btnColor: const Color(0xFF0284C7),
            onTap: () => onStartMode('Baglama', 582),
            primaryText: primaryTextColor,
            secondaryText: secondaryTextColor,
          ),
        ],
      ),
    );
  }
}

class MemorizationVazifeRow extends StatelessWidget {
  final String iconEmoji;
  final String title;
  final String subtitle;
  final String btnText;
  final Color btnColor;
  final VoidCallback onTap;
  final Color primaryText;
  final Color secondaryText;

  const MemorizationVazifeRow({
    super.key,
    required this.iconEmoji,
    required this.title,
    required this.subtitle,
    required this.btnText,
    required this.btnColor,
    required this.onTap,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(iconEmoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11.5, color: secondaryText),
              ),
            ],
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: btnColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: onTap,
          child: Text(
            btnText,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
