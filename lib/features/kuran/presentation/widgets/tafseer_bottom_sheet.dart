import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/meal_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/services/tafseer_service.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import 'tafseer_content_section.dart';
import 'tafseer_library_manager_sheet.dart';
import 'tafseer_meal_comparison_section.dart';
import 'tafseer_sheet_header_and_verse_card.dart';

export 'tafseer_library_manager_sheet.dart';

class TafseerBottomSheet extends ConsumerStatefulWidget {
  final int surahId;
  final int verseId;
  final String surahName;
  final String arabicText;
  final String mealText;
  final int initialTab; // 0: Tefsir, 1: Meâl Karşılaştırma

  const TafseerBottomSheet({
    super.key,
    required this.surahId,
    required this.verseId,
    required this.surahName,
    required this.arabicText,
    required this.mealText,
    this.initialTab = 0,
  });

  static Future<void> show(
    BuildContext context, {
    QuranAyatModel? ayat,
    int? surahId,
    int? verseId,
    String? surahName,
    String? arabicText,
    String? mealText,
    int initialTab = 0,
  }) {
    final resolvedSurahId = ayat?.sureId ?? surahId ?? 1;
    final resolvedVerseId = ayat?.ayetId ?? verseId ?? 1;
    final resolvedSurahName =
        ayat?.sure?.sureNameTurkish ?? surahName ?? 'Fâtiha';
    final resolvedArabic = arabicText ??
        (ayat != null
            ? QuranWordHighlighter.cleanArabicText(ayat.ayetText)
            : '');
    final resolvedMeal = mealText ?? '';

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TafseerBottomSheet(
        surahId: resolvedSurahId,
        verseId: resolvedVerseId,
        surahName: resolvedSurahName,
        arabicText: resolvedArabic,
        mealText: resolvedMeal,
        initialTab: initialTab,
      ),
    );
  }

  @override
  ConsumerState<TafseerBottomSheet> createState() => _TafseerBottomSheetState();
}

class _TafseerBottomSheetState extends ConsumerState<TafseerBottomSheet> {
  late int _selectedTab;
  bool _isLoadingTafseer = true;
  bool _isCurrentSourceDownloaded = false;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  TafseerEntryResult? _tafseerEntry;
  Set<String> _downloadedTafseerIds = {};

  bool _isLoadingComparative = false;
  List<MealComparisonEntry> _comparativeMeals = [];
  String? _transliterationText;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _refreshTafseerState();
    _loadComparativeMeals();
  }

  Future<void> _refreshTafseerState() async {
    if (!mounted) return;
    setState(() => _isLoadingTafseer = true);

    final service = ref.read(tafseerServiceProvider);
    final activeId = ref.read(activeTafseerSourceProvider);
    final downloadedIds = await service.getDownloadedSourceIds();
    final isDownloaded = downloadedIds.contains(activeId);

    TafseerEntryResult? entry;
    if (isDownloaded) {
      entry = await service.getTafseerEntry(
        widget.surahId,
        widget.verseId,
        widget.surahName,
        sourceId: activeId,
      );
    }

    if (!mounted) return;
    setState(() {
      _downloadedTafseerIds = downloadedIds.toSet();
      _isCurrentSourceDownloaded = isDownloaded;
      _tafseerEntry = entry;
      _isLoadingTafseer = false;
    });

    if (!isDownloaded && downloadedIds.isEmpty && !_isDownloading) {
      _downloadSelectedTafseer(activeId);
    }
  }

  Future<void> _loadComparativeMeals() async {
    if (!mounted) return;
    setState(() => _isLoadingComparative = true);

    final mealService = ref.read(mealServiceProvider);
    final selectedSources = ref.read(comparisonMealSourcesProvider);
    final showTranslit = ref.read(showTransliterationProvider);

    final entries = await mealService.getComparativeMeals(
      widget.surahId,
      widget.verseId,
      sourceIds: selectedSources,
      defaultDiyanetText: widget.mealText,
    );

    String? translit;
    if (showTranslit) {
      translit = await mealService.getTransliteration(
        widget.surahId,
        widget.verseId,
      );
    }

    if (!mounted) return;
    setState(() {
      _comparativeMeals = entries;
      _transliterationText = translit;
      _isLoadingComparative = false;
    });
  }

  Future<void> _downloadSelectedTafseer(String sourceId) async {
    if (_isDownloading) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.02;
    });

    final service = ref.read(tafseerServiceProvider);
    final ok = await service.downloadSource(
      sourceId,
      onProgress: (p) {
        if (mounted) setState(() => _downloadProgress = p);
      },
    );

    if (!mounted) return;
    setState(() => _isDownloading = false);

    if (ok) {
      await _refreshTafseerState();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tefsir paketi indirilemedi. Lütfen internet bağlantınızı kontrol edin.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _shareVerseCard({String? customMealText, String? customAuthor}) {
    HapticFeedback.lightImpact();
    final refLabel = customAuthor != null
        ? '${widget.surahName} Sûresi, ${widget.verseId}. Âyet • $customAuthor'
        : '${widget.surahName} Sûresi, ${widget.verseId}. Âyet';
    ZikirSharePreviewModal.show(
      context: context,
      zikirName: refLabel,
      arabicText: widget.arabicText,
      virtue: customMealText ?? widget.mealText,
      customSource: refLabel,
      category: 'Kur\'an Tilaveti',
      currentCount: 0,
      targetCount: 1,
      totalCount: 0,
      initialShowCounterStats: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF15191C) : const Color(0xFFFDFBF7);
    final cardBg = isDark ? const Color(0xFF1E2428) : const Color(0xFFF5EFE2);
    final textColor = isDark ? const Color(0xFFF1ECE1) : const Color(0xFF2B2118);
    final subTextColor =
        isDark ? const Color(0xFFA59E92) : const Color(0xFF6B5848);
    final accentColor =
        isDark ? const Color(0xFFD4AF37) : const Color(0xFFA64B2A);
    final activeTafseerId = ref.watch(activeTafseerSourceProvider);
    final activeSourceInfo = TafseerService.getSourceInfo(activeTafseerId);
    final fontSettings = ref.watch(kuranFontSettingsProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.50,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              TafseerSheetHeaderBar(
                surahName: widget.surahName,
                verseId: widget.verseId,
                accentColor: accentColor,
                subTextColor: subTextColor,
                onDecreaseFont: () => ref
                    .read(kuranFontSettingsProvider.notifier)
                    .setMealFontSize(fontSettings.mealFontSize - 1.5),
                onIncreaseFont: () => ref
                    .read(kuranFontSettingsProvider.notifier)
                    .setMealFontSize(fontSettings.mealFontSize + 1.5),
                onShare: () => _shareVerseCard(),
                onClose: () => Navigator.of(context).pop(),
              ),
              TafseerModeSwitcherBar(
                selectedTab: _selectedTab,
                cardBg: cardBg,
                accentColor: accentColor,
                textColor: textColor,
                subTextColor: subTextColor,
                isDark: isDark,
                onTabSelected: (idx) => setState(() => _selectedTab = idx),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                  children: [
                    TafseerVerseHeaderCard(
                      verseId: widget.verseId,
                      arabicText: widget.arabicText,
                      mealText: widget.mealText,
                      cardBg: cardBg,
                      accentColor: accentColor,
                      textColor: textColor,
                      subTextColor: subTextColor,
                      fontSettings: fontSettings,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 18),
                    if (_selectedTab == 0)
                      TafseerContentSection(
                        activeSourceInfo: activeSourceInfo,
                        downloadedTafseerIds: _downloadedTafseerIds,
                        isLoading: _isLoadingTafseer,
                        isCurrentSourceDownloaded: _isCurrentSourceDownloaded,
                        isDownloading: _isDownloading,
                        downloadProgress: _downloadProgress,
                        tafseerEntry: _tafseerEntry,
                        textColor: textColor,
                        subTextColor: subTextColor,
                        accentColor: accentColor,
                        cardBg: cardBg,
                        fontSize: fontSettings.mealFontSize,
                        onOpenLibraryManager: () async {
                          await TafseerLibraryManagerSheet.show(context);
                          await _refreshTafseerState();
                        },
                        onSelectSource: (id) async {
                          await ref
                              .read(activeTafseerSourceProvider.notifier)
                              .setSource(id);
                          await _refreshTafseerState();
                        },
                        onDownloadActiveSource: () =>
                            _downloadSelectedTafseer(activeSourceInfo.id),
                      )
                    else
                      TafseerMealComparisonSection(
                        isLoadingComparative: _isLoadingComparative,
                        comparativeMeals: _comparativeMeals,
                        transliterationText: _transliterationText,
                        textColor: textColor,
                        subTextColor: subTextColor,
                        accentColor: accentColor,
                        cardBg: cardBg,
                        fontSize: fontSettings.mealFontSize,
                        onMealsChanged: _loadComparativeMeals,
                        onShareMeal: _shareVerseCard,
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
