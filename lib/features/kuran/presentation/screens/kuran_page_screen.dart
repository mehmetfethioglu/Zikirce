import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../ezber/presentation/screens/interactive_talim_screen.dart';
import '../../../ezber/presentation/screens/kelime_takipli_dinleme_screen.dart';
import '../../../ezber/presentation/screens/memorization_screen.dart';
import '../../../ezber/providers/ezber_providers.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../hatim/presentation/screens/mukabele_hatim_screen.dart';
import '../../../hatim/presentation/widgets/hatim_duasi_modal.dart';
import '../../../hatim/presentation/widgets/hatim_sync_gate.dart';
import '../../../hatim/providers/hatim_providers.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../widgets/kuran_juz_section.dart';
import '../widgets/kuran_page_modals.dart';
import '../widgets/kuran_quick_access_row.dart';
import '../widgets/kuran_surah_section.dart';
import '../widgets/kuran_talim_section.dart';
import '../widgets/mushaf_page_widget.dart';
import '../widgets/quick_surah_bottom_sheet.dart';
import '../widgets/quran_top_icon_ribbon.dart';
import '../widgets/tahrir_bookshelf_section.dart';
import '../widgets/talim_page_selection_bottom_sheet.dart';
import '../widgets/talim_selection_bottom_sheet.dart';
import 'islamic_book_reader_screen.dart';
import 'mushaf_screen.dart';

class KuranPageScreen extends ConsumerStatefulWidget {
  const KuranPageScreen({super.key});

  @override
  ConsumerState<KuranPageScreen> createState() => _KuranPageScreenState();
}

class _KuranPageScreenState extends ConsumerState<KuranPageScreen> {
  late DynamicSurahInfo _dynamicSurah;

  @override
  void initState() {
    super.initState();
    _dynamicSurah = SurahDataProvider.getDynamicSurah();
  }

  void _openIslamicBook(BuildContext ctx, IslamicShelfBook book) {
    Navigator.of(ctx).push(
      MaterialPageRoute(
        builder: (_) => IslamicBookReaderScreen(bookId: book.id),
      ),
    );
  }

  void _openMushafPage(
    int page, {
    Hatim? activeHatim,
    SureItem? targetSurah,
    String? streakKey,
    bool initialMealOnlyMode = false,
    MushafReadingMode? initialReadingMode,
  }) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => MushafScreen(
          initialPage: page.clamp(1, 605),
          activeHatim: activeHatim,
          targetSurah: targetSurah,
          streakKey: streakKey,
          initialMealOnlyMode: initialMealOnlyMode,
          initialReadingMode: initialReadingMode,
        ),
      ),
    );
  }

  void _openMukabeleScreen({
    Hatim? activeHatim,
    int initialPage = 1,
    int? initialJuz,
  }) {
    HatimSyncGate.checkAndProceed(
      context: context,
      ref: ref,
      onProceed: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (_) => MukabeleHatimScreen(
              activeHatim: activeHatim,
              initialPage: initialPage.clamp(1, 605),
              initialJuz: initialJuz,
            ),
          ),
        );
      },
    );
  }

  Future<void> _showQuickSurahSheet() async {
    final selectedSurah = await showModalBottomSheet<SureItem>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QuickSurahBottomSheet(),
    );
    if (selectedSurah != null) {
      _openMushafPage(selectedSurah.startPage, targetSurah: selectedSurah);
    }
  }

  Future<void> _showTalimSelection(
    String modeKey,
    String modeTitle,
    String modeIcon,
    Color modeColor,
  ) async {
    final selectedPage = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TalimPageSelectionBottomSheet(
        modeKey: modeKey,
        modeTitle: modeTitle,
        modeIcon: modeIcon,
        modeColor: modeColor,
        initialPage: 1,
      ),
    );
    if (selectedPage != null && selectedPage >= 1 && selectedPage <= 605 && mounted) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => InteractiveTalimScreen(
            modeKey: modeKey,
            pageNumber: selectedPage,
          ),
        ),
      );
    }
  }

  Future<void> _showKelimeTakipliSelection() async {
    final result = await TalimSelectionBottomSheet.show(
      context,
      modeKey: 'KelimeTakip',
      modeTitle: 'Kelime Takipli Dinleme',
      modeIcon: '🎧',
      modeColor: const Color(0xFF0D9488),
      initialPage: 1,
      isAudioSyncListening: true,
    );
    if (result != null && mounted) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => KelimeTakipliDinlemeScreen(
            targetType: result.type,
            targetId: result.id,
            startAyah: result.startAyah,
            endAyah: result.endAyah,
            customTitle: result.customTitle,
          ),
        ),
      );
    }
  }

  void _showCreateHatimDialog() {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (_) => CreateHatimDialog(
        initialTitle: l10n.isTurkish ? 'Şahsi Hatim' : 'Personal Hatim',
        onOpenHatimDuasi: () => HatimDuasiModal.show(context),
        onCreateHatim: (title) {
          ref.read(hatimNotifierProvider).createHatim(title: title, isGroup: false);
          _openMushafPage(1);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF141416) : const Color(0xFFECF3F0);
    final primaryText = isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA89888) : const Color(0xFF506861);
    final accentGreen = isDark ? const Color(0xFF3EA388) : const Color(0xFF2D7D76);
    final cardBg = isDark ? const Color(0xFF23262F) : const Color(0xFFFFFFFF);
    final borderStroke = isDark ? const Color(0xFF33343A) : const Color(0xFFD8E5E1);
    final layout = FoldableLayoutInfo.of(context);
    final streaks = ref.watch(surahStreaksProvider).valueOrNull ?? const SurahStreaksData();

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                layout.isNarrowCoverScreen ? 14.0 : 20.0,
                12,
                layout.isNarrowCoverScreen ? 14.0 : 20.0,
                layout.useNavigationRail ? 28.0 : 100.0,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  QuranTopIconRibbon(
                    onNavigateToPage: (page) => _openMushafPage(page),
                    onOpenCompletedHatim: (h) => HatimDuasiModal.show(
                      context,
                      completedHatim: h,
                      onRestartHatim: () => _openMushafPage(1, activeHatim: h),
                    ),
                    onOpenBadgeDetail: ({required title, required icon, required description, required category}) =>
                        showKuranBadgeDetailModal(
                      context: context,
                      title: title,
                      icon: icon,
                      description: description,
                      category: category,
                    ),
                    onOpenStreakDetail: (t, curr, target, blessing) => showKuranBadgeDetailModal(
                      context: context,
                      title: '$t Virdi',
                      icon: '🌿',
                      description: 'Mevcut İlerleme: $curr/$target Gün.\n$blessing için her gün düzenli olarak devam edin.',
                      category: '40 Günlük Sure Virdi',
                    ),
                    onOpenMukabeleScreen: () => _openMukabeleScreen(),
                  ),
                  const SizedBox(height: 16),
                  TahrirBookshelfSection(onOpenBook: _openIslamicBook),
                  KuranQuickAccessSection(
                    activeMukabeleAsync: ref.watch(activeMukabeleHatimProvider),
                    hatimsAsync: ref.watch(hatimListStreamProvider),
                    hatimStats: ref.watch(hatimStatsProvider).valueOrNull,
                    streaks: streaks,
                    dynamicSurah: _dynamicSurah,
                    primaryTextColor: primaryText,
                    accentGreen: accentGreen,
                    onOpenMushaf: _openMushafPage,
                    onOpenMukabele: _openMukabeleScreen,
                    onShowQuickSurahSheet: _showQuickSurahSheet,
                    onShowCreateHatimDialog: _showCreateHatimDialog,
                  ),
                  const SizedBox(height: 20),
                  KuranJuzSection(
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    accentGreen: accentGreen,
                    onOpenPage: (p) => _openMushafPage(p),
                    onOpenMukabeleJuz: (juz, page) => _openMukabeleScreen(initialPage: page, initialJuz: juz),
                  ),
                  const SizedBox(height: 20),
                  KuranSurahSection(
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    accentGreen: accentGreen,
                    onSearchSurah: _showQuickSurahSheet,
                    onOpenSurah: (s) => _openMushafPage(s.startPage, targetSurah: s),
                  ),
                  const SizedBox(height: 22),
                  KuranTalimSection(
                    plansAsync: ref.watch(memorizationPlansStreamProvider),
                    todayHafizLog: ref.watch(todayHafizlikLogProvider).valueOrNull,
                    isDark: isDark,
                    primaryTextColor: primaryText,
                    accentGreen: accentGreen,
                    onOpenMemorization: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MemorizationScreen()),
                    ),
                    onOpenKelimeTakip: _showKelimeTakipliSelection,
                    onOpenTalimMode: _showTalimSelection,
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
