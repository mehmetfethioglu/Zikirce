import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/islamic_special_days_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/share_utils.dart';
import '../../../kuran/providers/kuran_typography_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/zikir_share_image_exporter.dart';
import '../../domain/share_card_data_helper.dart';
import 'zikir_share_card_widget.dart';
import 'zikir_share_preview_chrome.dart';
import 'zikir_share_studio_chips.dart';
import 'zikir_share_studio_controls.dart';

class ZikirSharePreviewModal extends ConsumerStatefulWidget {
  final String zikirName;
  final String? arabicText;
  final String? virtue;
  final String? customSource;
  final SpiritualQuote? initialQuote;
  final String category;
  final int currentCount;
  final int targetCount;
  final int totalCount;
  final String? arabicFontFamily;
  final ZikirShareCardTheme? initialTheme;
  final bool initialShowCounterStats;

  const ZikirSharePreviewModal({
    super.key,
    required this.zikirName,
    this.arabicText,
    this.virtue,
    this.customSource,
    this.initialQuote,
    required this.category,
    required this.currentCount,
    required this.targetCount,
    required this.totalCount,
    this.arabicFontFamily,
    this.initialTheme,
    this.initialShowCounterStats = true,
  });

  static Future<void> show({
    required BuildContext context,
    required String zikirName,
    String? arabicText,
    String? virtue,
    String? customSource,
    SpiritualQuote? initialQuote,
    String category = 'Günlük Zikir',
    int currentCount = 0,
    int targetCount = 33,
    int totalCount = 0,
    String? arabicFontFamily,
    ZikirShareCardTheme? initialTheme,
    bool initialShowCounterStats = true,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ZikirSharePreviewModal(
        zikirName: zikirName,
        arabicText: arabicText,
        virtue: virtue,
        customSource: customSource,
        initialQuote: initialQuote,
        category: category,
        currentCount: currentCount,
        targetCount: targetCount,
        totalCount: totalCount,
        arabicFontFamily: arabicFontFamily,
        initialTheme: initialTheme,
        initialShowCounterStats: initialShowCounterStats,
      ),
    );
  }

  @override
  ConsumerState<ZikirSharePreviewModal> createState() =>
      _ZikirSharePreviewModalState();
}

class _ZikirSharePreviewModalState
    extends ConsumerState<ZikirSharePreviewModal> {
  final GlobalKey _cardRepaintKey = GlobalKey();
  ZikirShareCardFormat _selectedFormat = ZikirShareCardFormat.story9x16;
  late ZikirShareCardTheme _selectedTheme;
  ZikirShareTypographyStyle _selectedTypography =
      ZikirShareTypographyStyle.modernOutfit;
  ZikirSharePatternStyle _selectedPattern = ZikirSharePatternStyle.mihrapSufi;

  late String _activeZikirName;
  late String _activeCategory;
  String? _activeArabicText;
  String? _activeVirtue;
  String? _activeSource;
  SpiritualQuote? _explicitQuote;
  int _quoteIndex = 0;

  late bool _showCounterStats;
  bool _showArabicText = true;
  String? _selectedGreeting;
  int _selectedNoteIndex = 0;
  bool _isGeneratingImage = false;

  @override
  void initState() {
    super.initState();
    _activeZikirName = widget.zikirName;
    _activeCategory = widget.category;
    _activeArabicText = widget.arabicText;
    _activeVirtue = widget.virtue;
    _activeSource = widget.customSource;
    _explicitQuote = widget.initialQuote;
    _showCounterStats = widget.initialShowCounterStats;
    _selectedTheme = widget.initialTheme ??
        ZikirShareThemeData.themeForGoalOrTask(
          goalType: widget.zikirName,
          category: widget.category,
        );

    final hasExplicitVerseFromReader =
        widget.customSource != null && widget.customSource!.trim().isNotEmpty;
    if (!hasExplicitVerseFromReader && widget.initialQuote == null) {
      final topicQuotes = ShareCardDataHelper.getQuotesForTopic(
        '$_activeZikirName $_activeCategory',
        rawVirtue: _activeVirtue,
        customSource: _activeSource,
        customArabic: _activeArabicText,
      );
      _quoteIndex = ShareCardDataHelper.nextDynamicQuoteIndex(
        '$_activeZikirName $_activeCategory',
        listLength: topicQuotes.length,
      );
    }
    _selectedGreeting = IslamicSpecialDaysService.detectSpecialDay()?.greetingTr;
  }

  SpiritualQuote _resolveActiveQuote() {
    return ShareCardDataHelper.resolveQuote(
      zikirName: _activeZikirName,
      category: _activeCategory,
      rawVirtue: _activeVirtue,
      customSource: _activeSource,
      customArabic: _activeArabicText,
      explicitQuote: _explicitQuote,
      quoteIndex: _quoteIndex,
    );
  }

  void _selectGoalPreset(ShareGoalPreset preset, bool isTurkish) {
    HapticFeedback.selectionClick();
    final nextName = isTurkish ? preset.badgeTitleTr : preset.badgeTitleEn;
    final nextCategory = isTurkish ? preset.labelTr : preset.labelEn;
    final topicQuotes =
        ShareCardDataHelper.getQuotesForTopic('$nextName $nextCategory');
    setState(() {
      _activeZikirName = nextName;
      _activeCategory = nextCategory;
      _activeArabicText = null;
      _activeVirtue = null;
      _activeSource = null;
      _explicitQuote = null;
      _quoteIndex = ShareCardDataHelper.nextDynamicQuoteIndex(
        '$nextName $nextCategory',
        listLength: topicQuotes.length,
        avoidIndex: _quoteIndex,
      );
      _selectedTheme = ZikirShareThemeData.themeForGoalOrTask(
        goalType: preset.id,
        category: preset.topic,
      );
    });
  }

  void _randomizeQuote() {
    HapticFeedback.lightImpact();
    final current = _resolveActiveQuote();
    final topicQuotes = ShareCardDataHelper.getQuotesForTopic(
      '$_activeZikirName $_activeCategory',
      rawVirtue: _activeVirtue,
      customSource: _activeSource,
      customArabic: _activeArabicText,
    );
    setState(() {
      _explicitQuote = null;
      _quoteIndex = ShareCardDataHelper.nextDynamicQuoteIndex(
        '$_activeZikirName $_activeCategory',
        listLength: topicQuotes.length,
        avoidIndex: _quoteIndex,
      );
      if (_resolveActiveQuote() == current && topicQuotes.length > 1) {
        _quoteIndex = (_quoteIndex + 1) % topicQuotes.length;
      }
    });
  }

  Future<void> _openQuotePicker() async {
    HapticFeedback.selectionClick();
    final current = _resolveActiveQuote();
    final topicKey = ShareCardDataHelper.resolveTopicKey(
      zikirName: _activeZikirName,
      category: _activeCategory,
    );
    final extraQuotes = ShareCardDataHelper.getQuotesForTopic(
      '$_activeZikirName $_activeCategory',
      rawVirtue: _activeVirtue,
      customSource: _activeSource,
      customArabic: _activeArabicText,
    );
    final picked = await SpiritualQuotePickerSheet.show(
      context: context,
      currentQuote: current,
      initialTopic: topicKey,
      extraQuotes: extraQuotes,
    );
    if (picked != null && mounted) {
      setState(() => _explicitQuote = picked);
    }
  }

  Future<void> _shareAsImage() async {
    if (_isGeneratingImage) return;
    final isTr = context.l10n.isTurkish;
    setState(() => _isGeneratingImage = true);
    HapticFeedback.mediumImpact();
    try {
      await Future.delayed(const Duration(milliseconds: 60));
      final boundary = _cardRepaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('RenderRepaintBoundary bulunamadı.');
      final image = await boundary.toImage(pixelRatio: 4.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Görsel baytları oluşturulamadı.');

      final filePath = await ZikirShareImageExporter.writeTempPng(
        byteData.buffer.asUint8List(),
      );
      final resolvedQuote = _resolveActiveQuote();
      final greetingPart =
          (_selectedGreeting != null && _selectedGreeting!.isNotEmpty)
              ? '✨ ${_selectedGreeting!}\n'
              : '';
      final caption = isTr
          ? '$greetingPart“${resolvedQuote.text}” (${resolvedQuote.source})\n— Zikirce İslâmî Yaşam ve Zikir Asistanı'
          : '$greetingPart“${resolvedQuote.text}” (${resolvedQuote.source})\n— Zikirce Islamic Life & Dhikr Assistant';
      if (mounted) {
        await ShareUtils.shareXFiles(
          [XFile(filePath)],
          text: caption,
          subject: '$_activeZikirName - Zikirce',
          context: context,
        );
      }
    } catch (e) {
      debugPrint('[ZikirSharePreviewModal] Görsel paylaşım hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Görsel oluşturulurken bir hata oluştu: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingImage = false);
    }
  }

  Future<void> _shareAsText() async {
    HapticFeedback.lightImpact();
    final isTr = context.l10n.isTurkish;
    final resolvedQuote = _resolveActiveQuote();
    final greetingPart =
        (_selectedGreeting != null && _selectedGreeting!.isNotEmpty)
            ? '✨ ${_selectedGreeting!}\n\n'
            : '';
    final arabicPart =
        (resolvedQuote.arabic != null && resolvedQuote.arabic!.isNotEmpty)
            ? '${resolvedQuote.arabic!}\n\n'
            : '';
    final shareText = isTr
        ? '$greetingPart$arabicPart“${resolvedQuote.text}”\n📖 (${resolvedQuote.source})\n\n— Zikirce İslâmî Yaşam ve Zikir Asistanı'
        : '$greetingPart$arabicPart“${resolvedQuote.text}”\n📖 (${resolvedQuote.source})\n\n— Zikirce Islamic Life & Dhikr Assistant';
    try {
      await ShareUtils.shareText(
        shareText,
        subject: '$_activeZikirName - Zikirce',
        context: context,
      );
    } catch (e) {
      debugPrint('[ZikirSharePreviewModal] Metin paylaşım hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Paylaşım başlatılırken bir hata oluştu: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTurkish = context.l10n.isTurkish;
    final watchedArabicFont = ref.watch(arabicFontFamilyProvider);
    final resolvedArabicFont = widget.arabicFontFamily ?? watchedArabicFont;
    final activePreset = ShareCardDataHelper.resolvePreset(
      zikirName: _activeZikirName,
      category: _activeCategory,
    );
    final isEzberGoalEnabled = ref.watch(
      userSettingsProvider.select((s) => s.isHafizlikRepeatGoalEnabled),
    );
    final visibleGoalPresets = ShareCardDataHelper.goalPresets
        .where((p) =>
            p.id != 'ezber' || isEzberGoalEnabled || activePreset.id == 'ezber')
        .toList();
    final activeQuote = _resolveActiveQuote();
    final activeNoteList = isTurkish
        ? ShareCardDataHelper.spiritualNotesTr
        : ShareCardDataHelper.spiritualNotesEn;
    final activeSpiritualNote =
        activeNoteList[_selectedNoteIndex.clamp(0, activeNoteList.length - 1)];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131920) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SharePreviewControlsGroup(
                isDark: isDark,
                isTurkish: isTurkish,
                presets: visibleGoalPresets,
                activePresetId: activePreset.id,
                activeQuote: activeQuote,
                selectedFormat: _selectedFormat,
                showArabicText: _showArabicText,
                showCounterStats: _showCounterStats,
                onClose: () => Navigator.of(context).pop(),
                onSelectPreset: (p) => _selectGoalPreset(p, isTurkish),
                onRandomize: _randomizeQuote,
                onOpenPicker: _openQuotePicker,
                onSelectFormat: (f) => setState(() => _selectedFormat = f),
                onToggleArabic: () =>
                    setState(() => _showArabicText = !_showArabicText),
                onToggleCounter: () =>
                    setState(() => _showCounterStats = !_showCounterStats),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.39,
                ),
                child: RepaintBoundary(
                  key: _cardRepaintKey,
                  child: ZikirShareCardWidget(
                    zikirName: _activeZikirName,
                    arabicText: activeQuote.arabic,
                    virtue: activeQuote.text,
                    source: activeQuote.source,
                    customQuote: activeQuote,
                    specialDayGreeting: _selectedGreeting,
                    spiritualNote: activeSpiritualNote,
                    category: _activeCategory,
                    currentCount: widget.currentCount,
                    targetCount: widget.targetCount,
                    totalCount: widget.totalCount,
                    quoteIndex: _quoteIndex,
                    format: _selectedFormat,
                    theme: _selectedTheme,
                    typographyStyle: _selectedTypography,
                    patternStyle: _selectedPattern,
                    showCounterStats: _showCounterStats,
                    showArabicText: _showArabicText,
                    arabicFontFamily: resolvedArabicFont,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ShareTypographyAndPatternStrip(
                selectedTypography: _selectedTypography,
                selectedPattern: _selectedPattern,
                isDark: isDark,
                onSelectTypography: (t) =>
                    setState(() => _selectedTypography = t),
                onSelectPattern: (p) => setState(() => _selectedPattern = p),
              ),
              const SizedBox(height: 8),
              ShareGreetingAndNoteStrip(
                isTurkish: isTurkish,
                selectedGreeting: _selectedGreeting,
                selectedNoteIndex: _selectedNoteIndex,
                totalNotesCount: activeNoteList.length,
                onSelectGreeting: (g) => setState(() => _selectedGreeting = g),
                onCycleNote: () => setState(
                  () => _selectedNoteIndex =
                      (_selectedNoteIndex + 1) % activeNoteList.length,
                ),
              ),
              const SizedBox(height: 10),
              ShareThemeSwatchesStrip(
                selectedTheme: _selectedTheme,
                isDark: isDark,
                onSelectTheme: (t) => setState(() => _selectedTheme = t),
              ),
              const SizedBox(height: 16),
              SharePreviewBottomActions(
                isDark: isDark,
                isGeneratingImage: _isGeneratingImage,
                onShareImage: _shareAsImage,
                onShareText: _shareAsText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
