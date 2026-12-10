import 'package:flutter/material.dart';

class MemorizationTalimGridSection extends StatelessWidget {
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onOpenAudioListening;
  final ValueChanged<String> onOpenMode;
  final VoidCallback? onOpenWorkshop;
  final VoidCallback? onOpenDigitalHoca;

  const MemorizationTalimGridSection({
    super.key,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.onOpenAudioListening,
    required this.onOpenMode,
    this.onOpenWorkshop,
    this.onOpenDigitalHoca,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hafızlık ve Talim Çalışmaları',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: primaryText,
          ),
        ),
        if (onOpenWorkshop != null) ...[
          const SizedBox(height: 10),
          _WorkshopHeroCard(
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryText: primaryText,
            secondaryText: secondaryText,
            onTap: onOpenWorkshop!,
          ),
        ],
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.25,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            MemorizationTalimGridCard(
              iconEmoji: '🎧',
              title: 'Kelime Takipli Dinleme',
              desc: 'Sayfa, Sûre, Cüz, Aşr Dinle',
              color: const Color(0xFF0D9488),
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              secondaryText: secondaryText,
              onTap: onOpenAudioListening,
            ),
            MemorizationTalimGridCard(
              iconEmoji: '🧩',
              title: 'Kelime Bulmaca',
              desc: 'Dizilim & Sıralama',
              color: const Color(0xFF10B981),
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              secondaryText: secondaryText,
              onTap: () => onOpenMode('Yazarak'),
            ),
            MemorizationTalimGridCard(
              iconEmoji: '✍️',
              title: 'Boşluk Doldurma',
              desc: 'Dikkat & Hafıza',
              color: const Color(0xFFF59E0B),
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              secondaryText: secondaryText,
              onTap: () => onOpenMode('Bosluk'),
            ),
            MemorizationTalimGridCard(
              iconEmoji: '🔗',
              title: 'Sonraki Ayeti Bulma',
              desc: 'Ayet Sonu & Ulama',
              color: const Color(0xFF0284C7),
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              secondaryText: secondaryText,
              onTap: () => onOpenMode('Baglama'),
            ),
            MemorizationTalimGridCard(
              iconEmoji: '🎙️',
              title: 'Seslendirme & Tilavet',
              desc: 'Dinle & Tekrar Et',
              color: const Color(0xFFA855F7),
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              secondaryText: secondaryText,
              onTap: () => onOpenMode('Talim'),
            ),
            MemorizationTalimGridCard(
              iconEmoji: '🧑‍🏫',
              title: 'Dijital Hoca (STT)',
              desc: 'Sesli Ezber Dinlet',
              color: const Color(0xFF059669),
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              secondaryText: secondaryText,
              onTap: onOpenDigitalHoca ?? () => onOpenMode('Talim'),
            ),
          ],
        ),
      ],
    );
  }
}

class _WorkshopHeroCard extends StatelessWidget {
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onTap;

  const _WorkshopHeroCard({
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF0D9488);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: teal.withValues(alpha: 0.45), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: teal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Text('🧠', style: TextStyle(fontSize: 21)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '4 Aşamalı Ezber Atölyesi',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: primaryText),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Meal · Echo · Kümülatif Zincir · Kademeli Perde',
                      style: TextStyle(fontSize: 11, color: secondaryText),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: teal),
            ],
          ),
        ),
      ),
    );
  }
}

class MemorizationTalimGridCard extends StatelessWidget {
  final String iconEmoji;
  final String title;
  final String desc;
  final Color color;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onTap;

  const MemorizationTalimGridCard({
    super.key,
    required this.iconEmoji,
    required this.title,
    required this.desc,
    required this.color,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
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
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderStroke),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(iconEmoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: secondaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MemorizationFreePageLauncherCard extends StatelessWidget {
  final int manualSelectedPage;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color accentColor;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onStartTalim;

  const MemorizationFreePageLauncherCard({
    super.key,
    required this.manualSelectedPage,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.accentColor,
    required this.onPageChanged,
    required this.onStartTalim,
  });

  @override
  Widget build(BuildContext context) {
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
            'Serbest Sayfa Başlatma',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: primaryTextColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: manualSelectedPage > 1
                    ? () => onPageChanged(manualSelectedPage - 1)
                    : null,
              ),
              Text(
                'Sayfa $manualSelectedPage',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: manualSelectedPage < 604
                    ? () => onPageChanged(manualSelectedPage + 1)
                    : null,
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accentColor,
              inactiveTrackColor: accentColor.withValues(alpha: 0.2),
              thumbColor: accentColor,
              trackHeight: 4,
            ),
            child: Slider(
              value: manualSelectedPage.toDouble(),
              min: 1,
              max: 604,
              onChanged: (val) => onPageChanged(val.round()),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: onStartTalim,
            child: Text(
              '🕌 Sayfa $manualSelectedPage İçin Talim Başlat',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
