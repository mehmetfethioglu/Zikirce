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
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/share_utils.dart';
import 'streak_share_card_widget.dart';
import 'streak_share_preview_sections.dart';

class StreakSharePreviewModal extends ConsumerStatefulWidget {
  final int currentStreak;
  final int bestStreak;
  final int totalDays;
  final String rankName;
  final String rankBadge;
  final bool isGoldCompleted;
  final ZikirShareCardTheme? initialTheme;

  const StreakSharePreviewModal({
    super.key,
    required this.currentStreak,
    this.bestStreak = 0,
    this.totalDays = 0,
    this.rankName = 'Mübtedi',
    this.rankBadge = '🌱',
    this.isGoldCompleted = false,
    this.initialTheme,
  });

  static Future<void> show(
    BuildContext context, {
    required int currentStreak,
    int bestStreak = 0,
    int totalDays = 0,
    String rankName = 'Mübtedi',
    String rankBadge = '🌱',
    bool isGoldCompleted = false,
    ZikirShareCardTheme? initialTheme,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StreakSharePreviewModal(
        currentStreak: currentStreak,
        bestStreak: bestStreak,
        totalDays: totalDays,
        rankName: rankName,
        rankBadge: rankBadge,
        isGoldCompleted: isGoldCompleted,
        initialTheme: initialTheme,
      ),
    );
  }

  @override
  ConsumerState<StreakSharePreviewModal> createState() =>
      _StreakSharePreviewModalState();
}

class _StreakSharePreviewModalState
    extends ConsumerState<StreakSharePreviewModal> {
  final GlobalKey _cardRepaintKey = GlobalKey();

  ZikirShareCardFormat _selectedFormat = ZikirShareCardFormat.story9x16;
  late ZikirShareCardTheme _selectedTheme;
  late SpiritualQuote _selectedQuote;
  bool _isGeneratingImage = false;

  @override
  void initState() {
    super.initState();
    _selectedTheme = widget.initialTheme ??
        (widget.isGoldCompleted
            ? ZikirShareCardTheme.midnightGold
            : ZikirShareThemeData.themeForGoalOrTask(goalType: 'streak'));
    _selectedQuote = ShareCardDataHelper.nextRandomQuote(topic: 'devamlilik');
  }

  void _randomizeQuote() {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedQuote = ShareCardDataHelper.nextRandomQuote(
        topic: 'devamlilik',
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
      initialTopic: 'devamlilik',
    );
    if (picked != null && mounted) {
      setState(() => _selectedQuote = picked);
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
      final caption = l10n.isTurkish
          ? '🔥 ${widget.currentStreak} Günlük İbadet Serisi • “${_selectedQuote.text}” (${_selectedQuote.source})\n— Zikirce İslâmî Yaşam ve Zikir Asistanı'
          : '🔥 ${widget.currentStreak} Days Dhikr Streak • “${_selectedQuote.text}” (${_selectedQuote.source})\n— Zikirce Islamic Life & Dhikr Assistant';

      if (mounted) {
        await ShareUtils.shareXFiles(
          [XFile(filePath)],
          text: caption,
          subject: 'Zikirce Gün Serisi',
          context: context,
        );
      }
    } catch (e) {
      debugPrint('[StreakSharePreviewModal] Görsel paylaşım hatası: $e');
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
    final shareText = l10n.isTurkish
        ? '🔥 ${widget.currentStreak} Günlük İbadet Serisi!\n🏆 En İyi Seri: ${widget.bestStreak} Gün\n🗓️ Toplam: ${widget.totalDays} Gün\n🌱 Makam: ${widget.rankName}\n\n“${_selectedQuote.text}” (${_selectedQuote.source})\n\n— Zikirce İslâmî Yaşam ve Zikir Asistanı'
        : '🔥 ${widget.currentStreak} Days Dhikr Streak!\n🏆 Best: ${widget.bestStreak} Days\n🗓️ Total: ${widget.totalDays} Days\n🌱 Rank: ${widget.rankName}\n\n“${_selectedQuote.text}” (${_selectedQuote.source})\n\n— Zikirce Islamic Life & Dhikr Assistant';

    try {
      await ShareUtils.shareText(
        shareText,
        subject: 'Zikirce İbadet Serisi',
        context: context,
      );
    } catch (e) {
      debugPrint('[StreakSharePreviewModal] Metin paylaşım hatası: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxPreviewHeight = MediaQuery.of(context).size.height * 0.42;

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
              StreakSharePreviewHeader(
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
              StreakShareFormatBar(
                selectedFormat: _selectedFormat,
                isDark: isDark,
                onFormatChanged: (f) => setState(() => _selectedFormat = f),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxPreviewHeight),
                child: RepaintBoundary(
                  key: _cardRepaintKey,
                  child: StreakShareCardWidget(
                    currentStreak: widget.currentStreak,
                    bestStreak: widget.bestStreak,
                    totalDays: widget.totalDays,
                    rankName: widget.rankName,
                    rankBadge: widget.rankBadge,
                    isGoldCompleted: widget.isGoldCompleted,
                    format: _selectedFormat,
                    theme: _selectedTheme,
                    quote: _selectedQuote,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              StreakShareThemeStrip(
                selectedTheme: _selectedTheme,
                isDark: isDark,
                onThemeChanged: (t) => setState(() => _selectedTheme = t),
              ),
              const SizedBox(height: 18),
              StreakShareActions(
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
