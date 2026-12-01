import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../kuran/presentation/widgets/zikirce_ayah_stop_marker.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/spiritual_virtue_texts.dart';

/// Perşembe Feraciye Duası ve Perşembe/Cuma Salâsı tam sayfa Arapça, okunuş ve fazilet ekranı.
class SpiritualVirtueScreen extends ConsumerStatefulWidget {
  final String initialTab;
  final Duration? autoPlayFrom;

  const SpiritualVirtueScreen({
    super.key,
    this.initialTab = 'feraciye',
    this.autoPlayFrom,
  });

  static Future<void> open(
    BuildContext context, {
    String initialTab = 'feraciye',
    Duration? autoPlayFrom,
  }) async {
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SpiritualVirtueScreen(
          initialTab: initialTab,
          autoPlayFrom: autoPlayFrom,
        ),
      ),
    );
    await SoundPoolService.stopPreview();
  }

  @override
  ConsumerState<SpiritualVirtueScreen> createState() =>
      _SpiritualVirtueScreenState();
}

class _SpiritualVirtueScreenState extends ConsumerState<SpiritualVirtueScreen> {
  late String _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab == 'sela' ? 'sela' : 'feraciye';
    if (widget.autoPlayFrom != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        SoundPoolService.playSoundByName(
          _selectedTab == 'sela' ? 'sela' : 'feraciye',
          startPosition: widget.autoPlayFrom,
        );
      });
    }
  }

  @override
  void dispose() {
    SoundPoolService.stopPreview();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final highlightDivineWords = ref.watch(highlightDivineWordsProvider);

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        backgroundColor: colors.pageBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: colors.primaryText),
        title: Text(
          isTr ? 'Feraciye Duası & Salâ Fazileti' : 'Virtue of Feraciye & Sala',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _VirtueTabButton(
                      title: isTr ? '🤲 Feraciye Duası' : '🤲 Feraciye Prayer',
                      isSelected: _selectedTab == 'feraciye',
                      colors: colors,
                      onTap: () => setState(() => _selectedTab = 'feraciye'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _VirtueTabButton(
                      title: isTr
                          ? '🕌 Perşembe & Cuma Salâsı'
                          : '🕌 Thursday & Friday Sala',
                      isSelected: _selectedTab == 'sela',
                      colors: colors,
                      onTap: () => setState(() => _selectedTab = 'sela'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: _VirtueTabContentBody(
                  isFeraciye: _selectedTab == 'feraciye',
                  colors: colors,
                  isTr: isTr,
                  arabicFont: arabicFont,
                  isBoldArabic: isBoldArabic,
                  highlightDivineWords: highlightDivineWords,
                  isDark: isDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VirtueTabButton extends StatelessWidget {
  final String title;
  final bool isSelected;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _VirtueTabButton({
    required this.title,
    required this.isSelected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : colors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? colors.accent : colors.borderStroke,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : colors.primaryText,
            ),
          ),
        ),
      ),
    );
  }
}

class _VirtueTabContentBody extends StatelessWidget {
  final bool isFeraciye;
  final AppThemeColors colors;
  final bool isTr;
  final String arabicFont;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final bool isDark;

  const _VirtueTabContentBody({
    required this.isFeraciye,
    required this.colors,
    required this.isTr,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final soundKey = isFeraciye ? 'feraciye' : 'sela';
    final listenLabel = isFeraciye
        ? (isTr ? 'Feraciye Duasını Sesli Dinle' : 'Listen to Feraciye Prayer')
        : (isTr ? 'Cuma & Perşembe Salâsını Dinle' : 'Listen to Sala Recitation');
    final clauses = isFeraciye
        ? SpiritualVirtueTexts.feraciyeClauses
        : SpiritualVirtueTexts.selaClauses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VirtueAudioListenBanner(
          colors: colors,
          isTr: isTr,
          soundKey: soundKey,
          label: listenLabel,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.borderStroke),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _VirtueQuranStyleArabicBox(
                clauses: clauses,
                arabicFont: arabicFont,
                isBoldArabic: isBoldArabic,
                highlightDivineWords: highlightDivineWords,
                isDark: isDark,
              ),
              if (isFeraciye)
                _FeraciyeTextsColumn(colors: colors, isTr: isTr)
              else
                _SelaTextsColumn(colors: colors, isTr: isTr),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeraciyeTextsColumn extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const _FeraciyeTextsColumn({required this.colors, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VirtueTextBlock(
          colors: colors,
          title: isTr ? 'Türkçe Okunuşu' : 'Transliteration',
          body: SpiritualVirtueTexts.feraciyeTranslit,
          italic: true,
        ),
        _VirtueTextBlock(
          colors: colors,
          title: isTr ? 'Anlamı' : 'Meaning',
          body: isTr
              ? SpiritualVirtueTexts.feraciyeMeaningTr
              : SpiritualVirtueTexts.feraciyeMeaningEn,
          muted: true,
        ),
        _VirtueTextBlock(
          colors: colors,
          title: isTr
              ? 'Fazileti ve Perşembe Akşamı Okunmasının Hikmeti'
              : 'Virtue & Wisdom of Reciting on Thursday Evening',
          body: isTr
              ? SpiritualVirtueTexts.feraciyeVirtueTr
              : SpiritualVirtueTexts.feraciyeVirtueEn,
          titleSize: 13.5,
          lineHeight: 1.55,
        ),
      ],
    );
  }
}

class _SelaTextsColumn extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const _SelaTextsColumn({required this.colors, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VirtueTextBlock(
          colors: colors,
          title: isTr
              ? 'Türkçe Okunuşu ve Anlamı'
              : 'Transliteration & Meaning',
          body: isTr
              ? SpiritualVirtueTexts.selaMeaningTr
              : SpiritualVirtueTexts.selaMeaningEn,
        ),
        _VirtueTextBlock(
          colors: colors,
          title: isTr
              ? 'Perşembe Gecesi ve Cuma Salâsının Fazileti'
              : 'Virtue of Thursday Night & Friday Sala',
          body: isTr
              ? SpiritualVirtueTexts.selaVirtueTr
              : SpiritualVirtueTexts.selaVirtueEn,
          titleSize: 13.5,
          lineHeight: 1.55,
        ),
      ],
    );
  }
}

class _VirtueTextBlock extends StatelessWidget {
  final AppThemeColors colors;
  final String title;
  final String body;
  final bool italic;
  final bool muted;
  final double titleSize;
  final double lineHeight;

  const _VirtueTextBlock({
    required this.colors,
    required this.title,
    required this.body,
    this.italic = false,
    this.muted = false,
    this.titleSize = 13,
    this.lineHeight = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Text(
          title,
          style: TextStyle(
            fontSize: titleSize,
            fontWeight: FontWeight.bold,
            color: colors.accent,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: TextStyle(
            fontSize: 13,
            height: lineHeight,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            color: muted ? colors.secondaryText : colors.primaryText,
          ),
        ),
      ],
    );
  }
}

class _VirtueAudioListenBanner extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final String soundKey;
  final String label;

  const _VirtueAudioListenBanner({
    required this.colors,
    required this.isTr,
    required this.soundKey,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: SoundPoolService.activePreviewSound,
      builder: (context, activePreview, _) {
        final isPlaying = activePreview == soundKey;
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticService.selectionClick();
            SoundPoolService.togglePreviewSound(soundKey);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isPlaying ? Colors.orangeAccent : colors.accent,
                width: 1.3,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isPlaying
                      ? Icons.stop_circle_rounded
                      : Icons.play_circle_fill_rounded,
                  color: isPlaying ? Colors.orangeAccent : colors.accent,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Text(
                  isPlaying
                      ? (isTr ? 'Tilaveti Durdur' : 'Stop Audio')
                      : label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: isPlaying ? Colors.orangeAccent : colors.accent,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VirtueQuranStyleArabicBox extends StatelessWidget {
  final List<String> clauses;
  final String arabicFont;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final bool isDark;

  const _VirtueQuranStyleArabicBox({
    required this.clauses,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.isDark,
  });

  static String _toArabicDigits(int number) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return number
        .toString()
        .split('')
        .map((ch) => digits[int.tryParse(ch) ?? 0])
        .join();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? const Color(0xFFF3EFE6) : const Color(0xFF1B1917);
    final baseStyle = TextStyle(
      fontFamily: arabicFont,
      fontSize: 24,
      height: 2.0,
      fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
      color: textColor,
    );
    final spans = <InlineSpan>[];
    for (int i = 0; i < clauses.length; i++) {
      spans.addAll(
        QuranWordHighlighter.buildHighlightedSpans(
          rawText: clauses[i],
          baseStyle: baseStyle,
          isDark: isDark,
          enabled: highlightDivineWords,
        ),
      );
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: ZikirceAyahStopMarker(
              number: _toArabicDigits(i + 1),
              isDark: isDark,
              isHighlight: false,
              fontFamily: arabicFont,
              size: 25,
            ),
          ),
        ),
      );
      if (i < clauses.length - 1) {
        spans.add(TextSpan(text: ' ', style: baseStyle));
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A221E) : const Color(0xFFFDFBF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.38),
          width: 1.0,
        ),
      ),
      child: Text.rich(
        TextSpan(children: spans),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
        strutStyle: StrutStyle(
          fontFamily: arabicFont,
          fontSize: 24,
          height: 2.0,
          forceStrutHeight: true,
        ),
      ),
    );
  }
}
