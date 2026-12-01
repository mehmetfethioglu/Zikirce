import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';

class KuranJuzSection extends StatelessWidget {
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color cardBg;
  final Color borderStroke;
  final Color accentGreen;
  final ValueChanged<int> onOpenPage;
  final void Function(int juzNo, int startPage) onOpenMukabeleJuz;

  const KuranJuzSection({
    super.key,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.cardBg,
    required this.borderStroke,
    required this.accentGreen,
    required this.onOpenPage,
    required this.onOpenMukabeleJuz,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n.quranPageJuzs,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: primaryTextColor,
              ),
            ),
            Text(
              '30 Cüz • Basılı tutarak dinle',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: secondaryTextColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: 30,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (ctx, index) {
              final juzNo = index + 1;
              final startPage = SurahDataProvider.getJuzStartPage(juzNo);
              return KuranJuzCard(
                juzNo: juzNo,
                startPage: startPage,
                cardBg: cardBg,
                borderStroke: borderStroke,
                accentColor: accentGreen,
                secondaryTextColor: secondaryTextColor,
                onTap: () => onOpenPage(startPage),
                onLongPress: () => showJuzActionSheet(
                  context: ctx,
                  juzNo: juzNo,
                  startPage: startPage,
                  onReadMushaf: () => onOpenPage(startPage),
                  onListenMukabele: () => onOpenMukabeleJuz(juzNo, startPage),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class KuranJuzCard extends StatelessWidget {
  final int juzNo;
  final int startPage;
  final Color cardBg;
  final Color borderStroke;
  final Color accentColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const KuranJuzCard({
    super.key,
    required this.juzNo,
    required this.startPage,
    required this.cardBg,
    required this.borderStroke,
    required this.accentColor,
    required this.secondaryTextColor,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: () {
          HapticService.selectionClick();
          onLongPress();
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 82,
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderStroke),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$juzNo. ${context.l10n.isTurkish ? 'Cüz' : 'Juz'}',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'S. $startPage',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: secondaryTextColor,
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

void showJuzActionSheet({
  required BuildContext context,
  required int juzNo,
  required int startPage,
  required VoidCallback onReadMushaf,
  required VoidCallback onListenMukabele,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _JuzActionSheetBody(
      sheetContext: ctx,
      juzNo: juzNo,
      startPage: startPage,
      onReadMushaf: onReadMushaf,
      onListenMukabele: onListenMukabele,
    ),
  );
}

class _JuzActionSheetBody extends StatelessWidget {
  final BuildContext sheetContext;
  final int juzNo;
  final int startPage;
  final VoidCallback onReadMushaf;
  final VoidCallback onListenMukabele;

  const _JuzActionSheetBody({
    required this.sheetContext,
    required this.juzNo,
    required this.startPage,
    required this.onReadMushaf,
    required this.onListenMukabele,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C2026) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$juzNo. Cüz ($startPage. Sayfa)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E2B27),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading:
                const Icon(Icons.menu_book_rounded, color: Color(0xFF2D7D76)),
            title: const Text('Mushaf Sayfasını Aç (Oku)'),
            onTap: () {
              Navigator.of(sheetContext).pop();
              onReadMushaf();
            },
          ),
          ListTile(
            leading:
                const Icon(Icons.headset_mic_rounded, color: Color(0xFFD4AF37)),
            title: const Text(
              'Mukabele ile Dinle / Takip Et',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('Kelime takipli ve sesli tilavet'),
            onTap: () {
              Navigator.of(sheetContext).pop();
              onListenMukabele();
            },
          ),
        ],
      ),
    );
  }
}
