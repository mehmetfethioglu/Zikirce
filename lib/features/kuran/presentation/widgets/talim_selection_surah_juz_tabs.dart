import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/audio_sync_service.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../providers/kuran_providers.dart';

/// Surah selection tab with search filter and surah list tiles.
class TalimSelectionSurahTab extends ConsumerWidget {
  final TextEditingController searchController;
  final String searchQuery;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<SureItem> onSelectSurah;

  const TalimSelectionSurahTab({
    super.key,
    required this.searchController,
    required this.searchQuery,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelectSurah,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final filteredSurahs = SurahDataProvider.surahs.where((s) {
      if (searchQuery.isEmpty) return true;
      final q = searchQuery.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.id.toString().contains(q) ||
          s.nameArabic.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: TextField(
            controller: searchController,
            style: TextStyle(fontSize: 13.5, color: primaryTextColor),
            decoration: InputDecoration(
              hintText: 'Sûre ara (Örn: Yasin, Fatiha, 36)...',
              hintStyle: TextStyle(color: secondaryTextColor, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: secondaryTextColor, size: 20),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        searchController.clear();
                        onClearSearch();
                      },
                    )
                  : null,
              filled: true,
              fillColor: cardBg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderStroke)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderStroke)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: modeColor, width: 1.5)),
            ),
            onChanged: onSearchChanged,
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            itemCount: filteredSurahs.length,
            itemBuilder: (context, idx) {
              final surah = filteredSurahs[idx];
              return _SurahListTileCard(
                surah: surah,
                arabicFont: arabicFont,
                modeColor: modeColor,
                cardBg: cardBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
                onTap: () => onSelectSurah(surah),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SurahListTileCard extends StatelessWidget {
  final SureItem surah;
  final String arabicFont;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const _SurahListTileCard({
    required this.surah,
    required this.arabicFont,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderStroke)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: modeColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          alignment: Alignment.center,
          child: Text('${surah.id}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: modeColor)),
        ),
        title: Text('${surah.name} Sûresi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: primaryTextColor)),
        subtitle: Text('${surah.ayetSayisi} Âyet • ${surah.type} • Sayfa ${surah.startPage}', style: TextStyle(fontSize: 11.5, color: secondaryTextColor)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QuranStyleArabicText(
              text: surah.nameArabic,
              fontFamilyOverride: arabicFont,
              fontSize: 18,
              height: 1.5,
              boldOverride: true,
              highlightDivineOverride: false,
              color: primaryTextColor,
              textAlign: TextAlign.right,
            ),
            const SizedBox(width: 8),
            Icon(Icons.play_circle_fill_rounded, color: modeColor, size: 26),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Juz 1-30 grid selection tab inside TalimSelectionBottomSheet.
class TalimSelectionJuzTab extends StatelessWidget {
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final ValueChanged<int> onSelectJuz;

  const TalimSelectionJuzTab({
    super.key,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onSelectJuz,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.6,
      ),
      itemCount: 30,
      itemBuilder: (context, idx) {
        final juzNumber = idx + 1;
        final (startPage, endPage) = AudioSyncService.getJuzPageRange(juzNumber);
        final startSurah = SurahDataProvider.getSurahForPage(startPage);
        return _JuzGridCard(
          juzNumber: juzNumber,
          startPage: startPage,
          endPage: endPage,
          surahName: startSurah?.name ?? 'Fâtiha',
          modeColor: modeColor,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
          onTap: () => onSelectJuz(juzNumber),
        );
      },
    );
  }
}

class _JuzGridCard extends StatelessWidget {
  final int juzNumber;
  final int startPage;
  final int endPage;
  final String surahName;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const _JuzGridCard({
    required this.juzNumber,
    required this.startPage,
    required this.endPage,
    required this.surahName,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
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
          decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderStroke)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('$juzNumber. Cüz', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: modeColor)),
                  Icon(Icons.play_circle_fill_rounded, color: modeColor, size: 20),
                ],
              ),
              const SizedBox(height: 4),
              Text('Sayfa $startPage - $endPage', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primaryTextColor)),
              const SizedBox(height: 2),
              Text(surahName, style: TextStyle(fontSize: 10.5, color: secondaryTextColor), overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
