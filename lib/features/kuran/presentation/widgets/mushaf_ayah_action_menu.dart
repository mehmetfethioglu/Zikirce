import 'package:flutter/material.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';
import 'tafseer_bottom_sheet.dart';
import 'tilavet_secdesi_guide_sheet.dart';

/// Âyet/durak işaretine dokunulduğunda açılan aksiya menüsü (Dinle, Tefsir, Karşılaştır, Paylaş).
void showMushafAyahActionMenu({
  required BuildContext context,
  required int pageNo,
  required QuranAyatModel ayat,
  required MealAyatModel? meal,
  required String? customMealText,
  required KuranAudioNotifier audioNotifier,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final surahTitle = ayat.sure?.sureNameTurkish ?? 'Sûre';
  final resolvedMeal = customMealText ?? meal?.ayetText ?? '';

  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MushafAyahActionSheetBody(
      sheetContext: ctx,
      hostContext: context,
      pageNo: pageNo,
      ayat: ayat,
      surahTitle: surahTitle,
      resolvedMeal: resolvedMeal,
      isDark: isDark,
      audioNotifier: audioNotifier,
    ),
  );
}

class _MushafAyahActionSheetBody extends StatelessWidget {
  final BuildContext sheetContext;
  final BuildContext hostContext;
  final int pageNo;
  final QuranAyatModel ayat;
  final String surahTitle;
  final String resolvedMeal;
  final bool isDark;
  final KuranAudioNotifier audioNotifier;

  const _MushafAyahActionSheetBody({
    required this.sheetContext,
    required this.hostContext,
    required this.pageNo,
    required this.ayat,
    required this.surahTitle,
    required this.resolvedMeal,
    required this.isDark,
    required this.audioNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final sheetBg = isDark ? const Color(0xFF14171C) : const Color(0xFFFAF7F0);
    final cardBg = isDark ? const Color(0xFF0F1216) : const Color(0xFFFFFFFF);
    final titleColor = isDark ? Colors.white : const Color(0xFF1B1917);
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE2DDD2);
    final secdeItem =
        TilavetSecdesiData.getSecdeForVerse(ayat.sureId, ayat.ayetId);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: borderColor, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(8)),
            ),
            Text(
              '$surahTitle Sûresi • ${ayat.ayetId}. Âyet',
              style: TextStyle(fontFamily: 'Outfit', fontSize: 17, fontWeight: FontWeight.bold, color: titleColor),
            ),
            if (resolvedMeal.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                resolvedMeal,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Inter', fontSize: 13.5, height: 1.45, color: titleColor.withValues(alpha: 0.8)),
              ),
            ],
            const SizedBox(height: 16),
            _ActionOptionsList(
              sheetContext: sheetContext,
              hostContext: hostContext,
              pageNo: pageNo,
              ayat: ayat,
              surahTitle: surahTitle,
              resolvedMeal: resolvedMeal,
              secdeItem: secdeItem,
              isDark: isDark,
              cardBg: cardBg,
              titleColor: titleColor,
              borderColor: borderColor,
              audioNotifier: audioNotifier,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ActionOptionsList extends StatelessWidget {
  final BuildContext sheetContext;
  final BuildContext hostContext;
  final int pageNo;
  final QuranAyatModel ayat;
  final String surahTitle;
  final String resolvedMeal;
  final TilavetSecdeItem? secdeItem;
  final bool isDark;
  final Color cardBg;
  final Color titleColor;
  final Color borderColor;
  final KuranAudioNotifier audioNotifier;

  const _ActionOptionsList({
    required this.sheetContext,
    required this.hostContext,
    required this.pageNo,
    required this.ayat,
    required this.surahTitle,
    required this.resolvedMeal,
    required this.secdeItem,
    required this.isDark,
    required this.cardBg,
    required this.titleColor,
    required this.borderColor,
    required this.audioNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderColor)),
      child: Column(
        children: [
          if (secdeItem != null) ...[
            ListTile(
              leading: const Text('🕌', style: TextStyle(fontSize: 22)),
              title: Text(
                'Tilâvet Secdesi Rehberi (${secdeItem!.no}. Secde Âyeti)',
                style: TextStyle(color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309), fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text('Bu âyet tilâvet secdesi âyetidir (Vâcip). Secde rehberini ve takibini aç.', style: TextStyle(color: titleColor.withValues(alpha: 0.65), fontSize: 11.5)),
              onTap: () {
                Navigator.of(sheetContext).pop();
                TilavetSecdesiGuideSheet.show(hostContext, initialSecdeItem: secdeItem!);
              },
            ),
            Divider(height: 1, color: borderColor),
          ],
          ListTile(
            leading: const Icon(Icons.play_arrow_rounded, color: AppColors.gold500, size: 28),
            title: Text('Âyeti Dinle (Kelime Takipli Ses)', style: TextStyle(color: titleColor, fontWeight: FontWeight.w600, fontSize: 14)),
            onTap: () {
              Navigator.of(sheetContext).pop();
              audioNotifier.playVerse(ayat.sureId, ayat.ayetId, pageId: pageNo);
            },
          ),
          Divider(height: 1, color: borderColor),
          ListTile(
            leading: const Icon(Icons.menu_book_rounded, color: AppColors.emerald500, size: 25),
            title: Text('Tefsir Kütüphanesinden Oku', style: TextStyle(color: titleColor, fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('Diyanet Kur’ân Yolu, Beyzâvî, Mâtürîdî, Keşşâf, Râzî, İbn Kesîr', style: TextStyle(color: titleColor.withValues(alpha: 0.6), fontSize: 11.5)),
            onTap: () {
              Navigator.of(sheetContext).pop();
              TafseerBottomSheet.show(hostContext, ayat: ayat, mealText: resolvedMeal, initialTab: 0);
            },
          ),
          Divider(height: 1, color: borderColor),
          ListTile(
            leading: const Icon(Icons.compare_arrows_rounded, color: AppColors.gold500, size: 25),
            title: Text('Farklı Meâllerle Karşılaştır', style: TextStyle(color: titleColor, fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('Diyanet, Elmalılı, Çantay, Diyanet Vakfı, Ali Fikri Yavuz + Okunuş', style: TextStyle(color: titleColor.withValues(alpha: 0.6), fontSize: 11.5)),
            onTap: () {
              Navigator.of(sheetContext).pop();
              TafseerBottomSheet.show(hostContext, ayat: ayat, mealText: resolvedMeal, initialTab: 1);
            },
          ),
          Divider(height: 1, color: borderColor),
          ListTile(
            leading: const Icon(Icons.ios_share_rounded, color: AppColors.emerald500, size: 24),
            title: Text('Paylaşım Kartı Oluştur', style: TextStyle(color: titleColor, fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('Tahrir parşömen estetiğinde minimalist âyet kartı paylaş', style: TextStyle(color: titleColor.withValues(alpha: 0.6), fontSize: 11.5)),
            onTap: () {
              Navigator.of(sheetContext).pop();
              ZikirSharePreviewModal.show(
                context: hostContext,
                zikirName: '$surahTitle Sûresi, ${ayat.ayetId}. Âyet',
                arabicText: QuranWordHighlighter.cleanArabicText(ayat.ayetText),
                virtue: resolvedMeal.isNotEmpty ? resolvedMeal : ayat.ayetText,
                customSource: '$surahTitle Sûresi, ${ayat.ayetId}. Âyet',
                category: 'Kur’an',
                currentCount: pageNo,
                targetCount: 604,
                totalCount: pageNo,
                initialTheme: ZikirShareCardTheme.fajrDawn,
                initialShowCounterStats: false,
              );
            },
          ),
        ],
      ),
    );
  }
}
