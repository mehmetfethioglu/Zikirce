import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import 'quran_talim_detail_bottom_sheet.dart';

typedef OpenTalimSelectionCallback = void Function(
  String modeKey,
  String modeTitle,
  String modeIcon,
  Color modeColor,
);

class KuranTalimSection extends StatelessWidget {
  final AsyncValue<List<MemorizationPlan>> plansAsync;
  final HafizlikDailyLog? todayHafizLog;
  final bool isDark;
  final Color primaryTextColor;
  final Color accentGreen;
  final VoidCallback onOpenMemorization;
  final VoidCallback onOpenKelimeTakip;
  final OpenTalimSelectionCallback onOpenTalimMode;

  const KuranTalimSection({
    super.key,
    required this.plansAsync,
    required this.todayHafizLog,
    required this.isDark,
    required this.primaryTextColor,
    required this.accentGreen,
    required this.onOpenMemorization,
    required this.onOpenKelimeTakip,
    required this.onOpenTalimMode,
  });

  @override
  Widget build(BuildContext context) {
    final cards = _createCards(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TalimHeaderRow(
          primaryTextColor: primaryTextColor,
          accentGreen: accentGreen,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 165,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: cards.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, idx) => cards[idx],
          ),
        ),
      ],
    );
  }

  List<Widget> _createCards(BuildContext context) {
    final modes = [
      ('Bulmaca', '⊞', 'Bulmaca', 'Kelime Bulmaca', 'Kelimeleri sırasıyla dizin', TalimModeType.bulmaca, const Color(0xFF10B981), const Color(0xFF064E3B), const Color(0xFFE6F4EA), const Color(0xFF059669), const Color(0xFF34D399), const Color(0xFF065F46), '🧩'),
      ('Bosluk', '✍️', 'Boşluk', 'Boşluk Doldurma', 'Eksik kelimeleri bulun', TalimModeType.bosluk, const Color(0xFFF59E0B), const Color(0xFF78350F), const Color(0xFFFEF3C7), const Color(0xFFD97706), const Color(0xFFFBBF24), const Color(0xFF92400E), '✍️'),
      ('Baglama', '🔗', 'Sonraki Ayet', 'Ayet Bağlama', 'Ayet bağlama pratiği', TalimModeType.baglama, const Color(0xFF0284C7), const Color(0xFF075985), const Color(0xFFE0F2FE), const Color(0xFF0369A1), const Color(0xFF38BDF8), const Color(0xFF0369A1), '🔗'),
      ('Talim', '🎙️', 'Sesli Talim', 'Ses Tanıma', 'Mikrofonla tilavet oku', TalimModeType.sesli, const Color(0xFFA855F7), const Color(0xFF581C87), const Color(0xFFF3E8FF), const Color(0xFF7E22CE), const Color(0xFFC084FC), const Color(0xFF6B21A8), '🎙️'),
    ];
    return [
      KuranTalimCard(
        iconEmoji: '📜',
        tag: 'Hafızlık',
        title: 'Hafızlık Takibi',
        subtitle: plansAsync.when(
          data: (plans) => '${plans.length} Sayfa Ezberlenen',
          loading: () => '0 Sayfa Ezberlenen',
          error: (_, __) => '0 Sayfa Ezberlenen',
        ),
        buttonText: 'Detay ➔',
        cardBg: isDark ? const Color(0xFF312E81) : const Color(0xFFEEF2FF),
        borderColor: isDark ? const Color(0xFF4F46E5) : const Color(0xFF6366F1),
        accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        buttonColor: const Color(0xFF6366F1),
        onCardTap: () => TalimModeDetailBottomSheet.show(
          context: context,
          modeType: TalimModeType.hafizlikTakip,
          plansCount: plansAsync.valueOrNull?.length ?? 0,
          todayLog: todayHafizLog,
          onStart: onOpenMemorization,
        ),
        onTap: onOpenMemorization,
      ),
      KuranTalimCard(
        iconEmoji: '🎧',
        tag: 'Kelime Takip',
        title: 'Kelime Takipli Dinleme',
        subtitle: 'Sayfa, sûre, cüz veya aşr dinle',
        buttonText: 'Başla ➔',
        cardBg: isDark ? const Color(0xFF0F3E3A) : const Color(0xFFE6F4F1),
        borderColor: isDark ? const Color(0xFF0D9488) : const Color(0xFF14B8A6),
        accentColor: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
        buttonColor: const Color(0xFF0D9488),
        onCardTap: () => TalimModeDetailBottomSheet.show(
          context: context,
          modeType: TalimModeType.kelimeTakip,
          onStart: onOpenKelimeTakip,
        ),
        onTap: onOpenKelimeTakip,
      ),
      for (final m in modes)
        KuranTalimCard(
          iconEmoji: m.$2,
          tag: m.$3,
          title: m.$4,
          subtitle: m.$5,
          buttonText: 'Başla ➔',
          cardBg: isDark ? m.$8 : m.$9,
          borderColor: isDark ? m.$10 : m.$7,
          accentColor: isDark ? m.$11 : m.$12,
          buttonColor: m.$7,
          onCardTap: () => TalimModeDetailBottomSheet.show(
            context: context,
            modeType: m.$6,
            onStart: () => onOpenTalimMode(m.$1, m.$4, m.$13, m.$7),
          ),
          onTap: () => onOpenTalimMode(m.$1, m.$4, m.$13, m.$7),
        ),
    ];
  }
}

class _TalimHeaderRow extends StatelessWidget {
  final Color primaryTextColor;
  final Color accentGreen;

  const _TalimHeaderRow({
    required this.primaryTextColor,
    required this.accentGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          context.l10n.translate('Quran_MemorizationDrills'),
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: primaryTextColor,
          ),
        ),
        Row(
          children: [
            Text(
              context.l10n.translate('Quran_ScrollHint'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: accentGreen,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_forward_rounded, size: 13, color: accentGreen),
          ],
        ),
      ],
    );
  }
}

class KuranTalimCard extends StatelessWidget {
  final String iconEmoji;
  final String tag;
  final String title;
  final String subtitle;
  final String buttonText;
  final Color cardBg;
  final Color borderColor;
  final Color accentColor;
  final Color buttonColor;
  final VoidCallback onTap;
  final VoidCallback? onCardTap;

  const KuranTalimCard({
    super.key,
    required this.iconEmoji,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.cardBg,
    required this.borderColor,
    required this.accentColor,
    required this.buttonColor,
    required this.onTap,
    this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onCardTap ?? onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 160,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(iconEmoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: accentColor.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
              Material(
                color: buttonColor,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    alignment: Alignment.center,
                    child: Text(
                      buttonText,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
