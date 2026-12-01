import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zikirce/features/zikir/data/zikir_share_image_exporter.dart';
import 'package:zikirce/features/zikir/domain/share_card_data_helper.dart';
import 'package:zikirce/features/zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/islamic_special_days_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/share_utils.dart';
import 'quick_stats_share_card_widget.dart';
import 'quick_stats_share_chrome.dart';
import 'quick_stats_share_controls.dart';

class QuickStatsSharePreviewModal extends ConsumerStatefulWidget {
  final String todayZikir;
  final String thisWeekZikir;
  final String dailyAvgZikir;
  final String totalZikir;
  final String quranPages;
  final String rankName;
  final String rankBadge;
  final ZikirShareCardTheme? initialTheme;

  const QuickStatsSharePreviewModal({
    super.key,
    required this.todayZikir,
    required this.thisWeekZikir,
    required this.dailyAvgZikir,
    required this.totalZikir,
    this.quranPages = '0',
    this.rankName = 'Mübtedi',
    this.rankBadge = '🌱',
    this.initialTheme,
  });

  static Future<void> show({
    required BuildContext context,
    required String todayZikir,
    required String thisWeekZikir,
    required String dailyAvgZikir,
    required String totalZikir,
    String quranPages = '0',
    String rankName = 'Mübtedi',
    String rankBadge = '🌱',
    ZikirShareCardTheme? initialTheme,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => QuickStatsSharePreviewModal(
        todayZikir: todayZikir,
        thisWeekZikir: thisWeekZikir,
        dailyAvgZikir: dailyAvgZikir,
        totalZikir: totalZikir,
        quranPages: quranPages,
        rankName: rankName,
        rankBadge: rankBadge,
        initialTheme: initialTheme,
      ),
    );
  }

  @override
  ConsumerState<QuickStatsSharePreviewModal> createState() =>
      _QuickStatsSharePreviewModalState();
}

class _QuickStatsSharePreviewModalState
    extends ConsumerState<QuickStatsSharePreviewModal> {
  final GlobalKey _cardRepaintKey = GlobalKey();

  ZikirShareCardFormat _selectedFormat = ZikirShareCardFormat.story9x16;
  late ZikirShareCardTheme _selectedTheme;
  late SpiritualQuote _selectedQuote;
  bool _isGeneratingImage = false;
  String _selectedGreetingMode = 'auto';

  @override
  void initState() {
    super.initState();
    _selectedTheme = widget.initialTheme ?? ZikirShareCardTheme.emeraldSufi;
    _selectedQuote = ShareCardDataHelper.nextRandomQuote(
      acrossAllTopics: true,
    );
  }

  void _randomizeQuote() {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedQuote = ShareCardDataHelper.nextRandomQuote(
        avoidQuote: _selectedQuote,
        acrossAllTopics: true,
      );
    });
  }

  Future<void> _openQuotePicker() async {
    HapticFeedback.selectionClick();
    final picked = await SpiritualQuotePickerSheet.show(
      context: context,
      currentQuote: _selectedQuote,
      initialTopic: 'zikir',
    );
    if (picked != null && mounted) {
      setState(() => _selectedQuote = picked);
    }
  }

  String? _resolveCurrentGreeting() {
    switch (_selectedGreetingMode) {
      case 'cuma':
        return 'Hayırlı Cumalar';
      case 'kandil':
        return 'Kandiliniz Mübarek Olsun';
      case 'ramazan':
        return 'Hayırlı Ramazanlar';
      case 'bayram':
        return 'Bayramınız Mübarek Olsun';
      case 'none':
        return null;
      case 'auto':
      default:
        return IslamicSpecialDaysService.getSpecialDay()?.greetingTr;
    }
  }

  Future<void> _shareAsImage() async {
    if (_isGeneratingImage) return;
    final l10n = context.l10n;
    setState(() => _isGeneratingImage = true);
    HapticFeedback.mediumImpact();

    try {
      await Future.delayed(const Duration(milliseconds: 60));
      final boundary = _cardRepaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('RenderRepaintBoundary bulunamadı.');
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 4.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Görsel baytları oluşturulamadı.');
      }

      final filePath = await ZikirShareImageExporter.writeTempPng(
        byteData.buffer.asUint8List(),
      );
      final greeting = _resolveCurrentGreeting();
      final greetingPart = greeting != null ? ' — $greeting ✨' : '';
      final caption = l10n.isTurkish
          ? '📊 İbadet & Zikir Özeti • “${_selectedQuote.text}” (${_selectedQuote.source})$greetingPart'
          : '📊 Spiritual Worship & Dhikr Summary • “${_selectedQuote.text}” (${_selectedQuote.source})$greetingPart';

      if (mounted) {
        await ShareUtils.shareXFiles(
          [XFile(filePath)],
          text: caption,
          subject: 'Zikirce İbadet Özeti',
          context: context,
        );
      }
    } catch (e) {
      debugPrint('[QuickStatsSharePreviewModal] Görsel paylaşım hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Görsel oluşturulurken bir hata oluştu: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingImage = false);
      }
    }
  }

  Future<void> _shareAsText() async {
    HapticFeedback.lightImpact();
    final l10n = context.l10n;
    final greeting = _resolveCurrentGreeting();
    final greetingPart = greeting != null ? '✨ $greeting ✨\n\n' : '';

    final shareText = l10n.isTurkish
        ? '$greetingPart📊 Zikirce İbadet & Maneviyat Özeti\n\n🎯 Bugün: ${widget.todayZikir} Zikir\n📅 Bu Hafta: ${widget.thisWeekZikir} Zikir\n📈 Günlük Ortalama: ${widget.dailyAvgZikir} Zikir\n✨ Toplam Zikir: ${widget.totalZikir}\n📖 Kur\'an Okuma: ${widget.quranPages} Sayfa\n🌱 Manevi Makam: ${widget.rankBadge} ${widget.rankName}\n\n“${_selectedQuote.text}” (${_selectedQuote.source})\n— Zikirce İslâmî Yaşam ve Zikir Asistanı'
        : '$greetingPart📊 Zikirce Spiritual Summary\n\n🎯 Today: ${widget.todayZikir} Dhikr\n📅 This Week: ${widget.thisWeekZikir} Dhikr\n📈 Daily Avg: ${widget.dailyAvgZikir} Dhikr\n✨ Total: ${widget.totalZikir}\n📖 Quran Reading: ${widget.quranPages} Pages\n🌱 Spiritual Rank: ${widget.rankBadge} ${widget.rankName}\n\n“${_selectedQuote.text}” (${_selectedQuote.source})\n— Zikirce Islamic Life & Dhikr Assistant';

    try {
      await ShareUtils.shareText(
        shareText,
        subject: 'Zikirce İbadet Özeti',
        context: context,
      );
    } catch (e) {
      debugPrint('[QuickStatsSharePreviewModal] Metin paylaşım hatası: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxPreviewHeight = MediaQuery.of(context).size.height * 0.40;
    final activeGreeting = _resolveCurrentGreeting();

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
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QuickStatsShareHeader(
                isDark: isDark,
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 8),
              ShareQuoteControlBar(
                activeQuote: _selectedQuote,
                onRandomize: _randomizeQuote,
                onOpenPicker: _openQuotePicker,
                isDark: isDark,
                compact: true,
              ),
              const SizedBox(height: 8),
              QuickStatsFormatBar(
                selectedFormat: _selectedFormat,
                isDark: isDark,
                onFormatChanged: (f) => setState(() => _selectedFormat = f),
              ),
              const SizedBox(height: 10),
              QuickStatsGreetingPicker(
                selectedMode: _selectedGreetingMode,
                isDark: isDark,
                onSelected: (m) => setState(() => _selectedGreetingMode = m),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxPreviewHeight),
                child: RepaintBoundary(
                  key: _cardRepaintKey,
                  child: QuickStatsShareCardWidget(
                    todayZikir: widget.todayZikir,
                    thisWeekZikir: widget.thisWeekZikir,
                    dailyAvgZikir: widget.dailyAvgZikir,
                    totalZikir: widget.totalZikir,
                    quranPages: widget.quranPages,
                    rankName: widget.rankName,
                    rankBadge: widget.rankBadge,
                    format: _selectedFormat,
                    theme: _selectedTheme,
                    specialDayGreeting: activeGreeting,
                    quote: _selectedQuote,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              QuickStatsThemeStrip(
                selectedTheme: _selectedTheme,
                isDark: isDark,
                onThemeChanged: (t) => setState(() => _selectedTheme = t),
              ),
              const SizedBox(height: 18),
              QuickStatsShareActions(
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
