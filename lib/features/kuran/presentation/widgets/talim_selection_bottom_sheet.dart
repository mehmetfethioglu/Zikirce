import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../ezber/presentation/screens/kelime_takipli_dinleme_screen.dart';
import 'talim_ashr_surah_picker_sheet.dart';
import 'talim_selection_ashr_tab.dart';
import 'talim_selection_page_tab.dart';
import 'talim_selection_surah_juz_tabs.dart';

export 'talim_ashr_presets.dart';

class TalimSelectionBottomSheet extends ConsumerStatefulWidget {
  final String modeKey;
  final String modeTitle;
  final String modeIcon;
  final Color modeColor;
  final int initialPage;
  final bool isAudioSyncListening;

  const TalimSelectionBottomSheet({
    super.key,
    required this.modeKey,
    required this.modeTitle,
    required this.modeIcon,
    required this.modeColor,
    this.initialPage = 1,
    this.isAudioSyncListening = false,
  });

  static Future<TalimSelectionResult?> show(
    BuildContext context, {
    required String modeKey,
    required String modeTitle,
    required String modeIcon,
    required Color modeColor,
    int initialPage = 1,
    bool isAudioSyncListening = false,
  }) {
    return showModalBottomSheet<TalimSelectionResult>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TalimSelectionBottomSheet(
        modeKey: modeKey,
        modeTitle: modeTitle,
        modeIcon: modeIcon,
        modeColor: modeColor,
        initialPage: initialPage,
        isAudioSyncListening: isAudioSyncListening,
      ),
    );
  }

  @override
  ConsumerState<TalimSelectionBottomSheet> createState() =>
      _TalimSelectionBottomSheetState();
}

class _TalimSelectionBottomSheetState
    extends ConsumerState<TalimSelectionBottomSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late int _currentPage;
  String _surahSearchQuery = '';
  final TextEditingController _surahSearchController = TextEditingController();

  int _ashrSelectedSurahId = 2; // Bakara
  int _ashrStartAyah = 285;
  int _ashrEndAyah = 286;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _currentPage = widget.initialPage.clamp(1, 605);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _surahSearchController.dispose();
    super.dispose();
  }

  void _setPage(int p) => setState(() => _currentPage = p.clamp(1, 605));

  String _getPageInfo(int page) {
    final juz = SurahDataProvider.getJuzForPage(page);
    SureItem? currentSurah;
    for (final s in SurahDataProvider.surahs) {
      if (s.startPage <= page) {
        currentSurah = s;
      } else {
        break;
      }
    }
    return '$juz. Cüz · ${currentSurah?.name ?? 'Fâtiha'} Sûresi';
  }

  void _submitResult(TalimSelectionResult result) =>
      Navigator.of(context).pop(result);

  void _openSurahPickerForAshr() {
    showTalimAshrSurahPickerSheet(
      context,
      selectedSurahId: _ashrSelectedSurahId,
      modeColor: widget.modeColor,
      onSelected: (s) {
        setState(() {
          _ashrSelectedSurahId = s.id;
          _ashrStartAyah = 1;
          _ashrEndAyah = s.ayetSayisi > 10 ? 10 : s.ayetSayisi;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF161B22) : const Color(0xFFFFFFFF);
    final primaryText =
        isDark ? const Color(0xFFE6EDF3) : const Color(0xFF1F2937);
    final secondaryText =
        isDark ? const Color(0xFF8B949E) : const Color(0xFF6B7280);
    final cardBg = isDark ? const Color(0xFF21262D) : const Color(0xFFF9FAFB);
    final borderStroke =
        isDark ? const Color(0xFF30363D) : const Color(0xFFE5E7EB);

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TalimSheetHeader(
              modeIcon: widget.modeIcon,
              modeTitle: widget.modeTitle,
              modeColor: widget.modeColor,
              primaryTextColor: primaryText,
              secondaryTextColor: secondaryText,
              borderStroke: borderStroke,
              cardBg: cardBg,
              tabController: _tabController,
              onClose: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  TalimSelectionPageTab(
                    currentPage: _currentPage,
                    infoText: _getPageInfo(_currentPage),
                    modeColor: widget.modeColor,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    onSetPage: _setPage,
                    onSubmitPage: () => _submitResult(
                      TalimSelectionResult(
                        type: TalimTargetType.page,
                        id: _currentPage,
                        title: 'Sayfa $_currentPage',
                      ),
                    ),
                  ),
                  TalimSelectionSurahTab(
                    searchController: _surahSearchController,
                    searchQuery: _surahSearchQuery,
                    modeColor: widget.modeColor,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    onSearchChanged: (v) => setState(() => _surahSearchQuery = v),
                    onClearSearch: () => setState(() => _surahSearchQuery = ''),
                    onSelectSurah: (surah) => _submitResult(
                      TalimSelectionResult(
                        type: TalimTargetType.surah,
                        id: surah.id,
                        title: '${surah.name} Sûresi',
                      ),
                    ),
                  ),
                  TalimSelectionJuzTab(
                    modeColor: widget.modeColor,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    onSelectJuz: (juzNo) => _submitResult(
                      TalimSelectionResult(
                        type: TalimTargetType.juz,
                        id: juzNo,
                        title: '$juzNo. Cüz',
                      ),
                    ),
                  ),
                  TalimSelectionAshrTab(
                    selectedSurahId: _ashrSelectedSurahId,
                    startAyah: _ashrStartAyah,
                    endAyah: _ashrEndAyah,
                    modeColor: widget.modeColor,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    onOpenSurahPicker: _openSurahPickerForAshr,
                    onStartAyahChanged: (v) => setState(() => _ashrStartAyah = v),
                    onEndAyahChanged: (v) => setState(() => _ashrEndAyah = v),
                    onSubmitAshr: ({
                      required int surahId,
                      required int startAyah,
                      required int endAyah,
                      required String title,
                    }) =>
                        _submitResult(
                      TalimSelectionResult(
                        type: TalimTargetType.ashr,
                        id: surahId,
                        title: title,
                        startAyah: startAyah,
                        endAyah: endAyah,
                        customTitle: title,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TalimSheetHeader extends StatelessWidget {
  final String modeIcon;
  final String modeTitle;
  final Color modeColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color borderStroke;
  final Color cardBg;
  final TabController tabController;
  final VoidCallback onClose;

  const _TalimSheetHeader({
    required this.modeIcon,
    required this.modeTitle,
    required this.modeColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.borderStroke,
    required this.cardBg,
    required this.tabController,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(color: borderStroke, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: modeColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
                alignment: Alignment.center,
                child: Text(modeIcon, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(modeTitle, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: primaryTextColor)),
                    const SizedBox(height: 2),
                    Text('Sayfa, Sûre, Cüz veya Aşr seçerek başlayın', style: TextStyle(fontSize: 11.5, color: secondaryTextColor)),
                  ],
                ),
              ),
              IconButton(icon: Icon(Icons.close_rounded, color: secondaryTextColor, size: 22), onPressed: onClose),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            height: 42,
            decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderStroke)),
            child: TabBar(
              controller: tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(color: modeColor, borderRadius: BorderRadius.circular(12)),
              labelColor: Colors.white,
              unselectedLabelColor: secondaryTextColor,
              labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              unselectedLabelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              tabs: const [
                Tab(text: '📄 Sayfa'),
                Tab(text: '📖 Sûre'),
                Tab(text: '✨ Cüz'),
                Tab(text: '📿 Aşr'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
