import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/services/tafseer_service.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/tilavet_secdesi_data.dart';
import 'tilavet_secdesi_guide_sheet.dart';
import 'zikirce_ayah_stop_marker.dart';

/// Sayfa bazlı gerçek tefsir okuma gövdesi (`MushafReadingMode.tafseer`).
class MushafPageTafseerBody extends ConsumerWidget {
  final QuranPageData pageData;
  final List<TafseerEntryResult> entries;
  final bool isLoading;
  final bool isDownloading;
  final double downloadProgress;
  final bool isCurrentDownloaded;
  final bool isDark;
  final String fontFamily;
  final double arabicFontSize;
  final double mealFontSize;
  final Color tezhipGold;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color headerFooterTextColor;
  final ValueChanged<String> onDownloadSource;

  const MushafPageTafseerBody({
    super.key,
    required this.pageData,
    required this.entries,
    required this.isLoading,
    required this.isDownloading,
    required this.downloadProgress,
    required this.isCurrentDownloaded,
    required this.isDark,
    required this.fontFamily,
    required this.arabicFontSize,
    required this.mealFontSize,
    required this.tezhipGold,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.headerFooterTextColor,
    required this.onDownloadSource,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeId = ref.watch(activeTafseerSourceProvider);
    final activeSource = TafseerService.getSourceInfo(activeId);
    final cardBg = isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF6);

    if (isLoading || isDownloading) {
      return _TafseerLoadingCard(
        activeSource: activeSource,
        isDownloading: isDownloading,
        downloadProgress: downloadProgress,
        cardBg: cardBg,
        tezhipGold: tezhipGold,
        headerFooterTextColor: headerFooterTextColor,
        primaryTextColor: primaryTextColor,
        secondaryTextColor: secondaryTextColor,
      );
    }

    if (!isCurrentDownloaded) {
      return _TafseerDownloadPromptCard(
        activeSource: activeSource,
        cardBg: cardBg,
        tezhipGold: tezhipGold,
        headerFooterTextColor: headerFooterTextColor,
        primaryTextColor: primaryTextColor,
        secondaryTextColor: secondaryTextColor,
        onDownload: () => onDownloadSource(activeSource.id),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
      itemCount: entries.length,
      itemBuilder: (_, index) => _TafseerEntryCard(
        entry: entries[index],
        pageData: pageData,
        cardBg: cardBg,
        isDark: isDark,
        fontFamily: fontFamily,
        arabicFontSize: arabicFontSize,
        mealFontSize: mealFontSize,
        tezhipGold: tezhipGold,
        primaryTextColor: primaryTextColor,
        secondaryTextColor: secondaryTextColor,
        headerFooterTextColor: headerFooterTextColor,
      ),
    );
  }
}

class _TafseerLoadingCard extends StatelessWidget {
  final TafseerSourceInfo activeSource;
  final bool isDownloading;
  final double downloadProgress;
  final Color cardBg;
  final Color tezhipGold;
  final Color headerFooterTextColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _TafseerLoadingCard({
    required this.activeSource,
    required this.isDownloading,
    required this.downloadProgress,
    required this.cardBg,
    required this.tezhipGold,
    required this.headerFooterTextColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tezhipGold.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                value: isDownloading && downloadProgress > 0 ? downloadProgress : null,
                color: headerFooterTextColor,
              ),
              const SizedBox(height: 16),
              Text(
                isDownloading
                    ? '${activeSource.title} İndiriliyor... %${(downloadProgress * 100).toInt()}'
                    : '${activeSource.shortTitle} Yükleniyor...',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Outfit', fontSize: 15, fontWeight: FontWeight.w800, color: primaryTextColor),
              ),
              const SizedBox(height: 6),
              Text(
                '${activeSource.author} • Bir kez indirildiğinde tamamen çevrimdışı çalışır.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: secondaryTextColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TafseerDownloadPromptCard extends StatelessWidget {
  final TafseerSourceInfo activeSource;
  final Color cardBg;
  final Color tezhipGold;
  final Color headerFooterTextColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onDownload;

  const _TafseerDownloadPromptCard({
    required this.activeSource,
    required this.cardBg,
    required this.tezhipGold,
    required this.headerFooterTextColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tezhipGold.withValues(alpha: 0.38)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_stories_rounded, size: 36, color: headerFooterTextColor),
              const SizedBox(height: 12),
              Text(activeSource.title, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Outfit', fontSize: 17, fontWeight: FontWeight.w800, color: primaryTextColor)),
              const SizedBox(height: 4),
              Text('${activeSource.author} • ${activeSource.sizeLabel}', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Outfit', fontSize: 13, fontWeight: FontWeight.w700, color: headerFooterTextColor)),
              const SizedBox(height: 10),
              Text(activeSource.description, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Inter', fontSize: 13, height: 1.5, color: secondaryTextColor)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: headerFooterTextColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: onDownload,
                  icon: const Icon(Icons.download_rounded),
                  label: Text('${activeSource.shortTitle} Paketini İndir ve Oku (${activeSource.sizeLabel})', style: const TextStyle(fontFamily: 'Outfit', fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TafseerEntryCard extends StatelessWidget {
  final TafseerEntryResult entry;
  final QuranPageData pageData;
  final Color cardBg;
  final bool isDark;
  final String fontFamily;
  final double arabicFontSize;
  final double mealFontSize;
  final Color tezhipGold;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color headerFooterTextColor;

  const _TafseerEntryCard({
    required this.entry,
    required this.pageData,
    required this.cardBg,
    required this.isDark,
    required this.fontFamily,
    required this.arabicFontSize,
    required this.mealFontSize,
    required this.tezhipGold,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.headerFooterTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final paragraphs = entry.tefsirText.split(RegExp(r'\n+')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    final matchingAyats = pageData.quranAyats.where((a) => a.sureId == entry.surahId && a.ayetId >= entry.startVerse && a.ayetId <= entry.endVerse).toList();
    TilavetSecdeItem? secdeItem;
    for (final a in matchingAyats) {
      secdeItem = TilavetSecdesiData.getSecdeForVerse(a.sureId, a.ayetId);
      if (secdeItem != null) break;
    }
    final combinedArabic = matchingAyats.map((a) => '${QuranWordHighlighter.cleanArabicText(a.ayetText)} ﴿${a.ayetId}﴾').join(' ');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: secdeItem != null ? const Color(0xFFD97706).withValues(alpha: 0.65) : tezhipGold.withValues(alpha: 0.32),
          width: secdeItem != null ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: tezhipGold.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(9)),
                child: Text(entry.title, style: TextStyle(fontFamily: 'Outfit', fontSize: 13, fontWeight: FontWeight.w800, color: headerFooterTextColor)),
              ),
              if (secdeItem != null) ...[
                const SizedBox(width: 6),
                ZikirceSecdeInlineBadge(isDark: isDark, compact: true, label: '${secdeItem.no}. Secde Âyeti', onTap: () => TilavetSecdesiGuideSheet.show(context, initialSecdeItem: secdeItem)),
              ],
              const SizedBox(width: 8),
              Expanded(child: Text(entry.source.shortTitle, style: TextStyle(fontFamily: 'Outfit', fontSize: 12, fontWeight: FontWeight.w600, color: secondaryTextColor))),
              IconButton(
                tooltip: 'Tefsiri Kopyala',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '${entry.title} (${entry.source.title})\n\n${entry.tefsirText}'));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tefsir metni panoya kopyalandı.'), behavior: SnackBarBehavior.floating));
                },
                icon: Icon(Icons.copy_rounded, size: 17, color: headerFooterTextColor),
              ),
            ],
          ),
          if (combinedArabic.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(combinedArabic, textAlign: TextAlign.right, textDirection: TextDirection.rtl, style: TextStyle(fontFamily: fontFamily, fontSize: arabicFontSize, height: 1.82, color: primaryTextColor)),
          ],
          if (entry.mealText.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: tezhipGold.withValues(alpha: isDark ? 0.08 : 0.10), borderRadius: BorderRadius.circular(12)),
              child: Text(entry.mealText.trim(), style: TextStyle(fontFamily: 'Inter', fontSize: mealFontSize, fontWeight: FontWeight.w600, height: 1.55, color: primaryTextColor)),
            ),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: tezhipGold.withValues(alpha: 0.22)),
          const SizedBox(height: 14),
          for (final para in paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectableText(para, style: TextStyle(fontFamily: 'Inter', fontSize: mealFontSize + 0.5, height: 1.72, color: primaryTextColor.withValues(alpha: 0.93))),
            ),
        ],
      ),
    );
  }
}
