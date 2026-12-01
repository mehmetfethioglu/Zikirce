import 'package:flutter/material.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/services/haptic_service.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../../core/utils/quran_word_highlighter.dart';
import '../../../providers/dashboard_providers.dart';

/// Arapça hat / Türkçe fazilet açıklaması geçişli zikir slaytı.
class FavoriteZikirPageSlide extends StatefulWidget {
  final FavoriteZikirCardItem item;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool highlightDivine;

  const FavoriteZikirPageSlide({
    super.key,
    required this.item,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.highlightDivine,
  });

  @override
  State<FavoriteZikirPageSlide> createState() => _FavoriteZikirPageSlideState();
}

class _FavoriteZikirPageSlideState extends State<FavoriteZikirPageSlide> {
  bool _showDescription = false;

  @override
  void didUpdateWidget(covariant FavoriteZikirPageSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id && _showDescription) {
      _showDescription = false;
    }
  }

  void _toggleDescription() {
    HapticService.selectionClick();
    setState(() => _showDescription = !_showDescription);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final descriptionText =
        l10n.isTurkish && widget.item.virtueSummary.trim().isNotEmpty
            ? widget.item.virtueSummary.trim()
            : '${widget.item.name} • ${widget.item.category}';

    return Semantics(
      button: true,
      label: _showDescription
          ? (l10n.isTurkish ? 'Zikrin Arapçasını göster' : 'Show Arabic text')
          : (l10n.isTurkish
              ? 'Zikir açıklamasını göster'
              : 'Show dhikr description'),
      child: GestureDetector(
        key: Key('favorite_zikir_slide_${widget.item.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: _toggleDescription,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            final scale = Tween<double>(begin: 0.96, end: 1.0).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: scale, child: child),
            );
          },
          child: _showDescription
              ? _ZikirDescriptionView(
                  key: ValueKey('favorite_zikir_description_${widget.item.id}'),
                  description: descriptionText,
                )
              : _ArabicCalligraphyFitBox(
                  key: ValueKey('favorite_zikir_arabic_${widget.item.id}'),
                  arabicText: widget.item.arabic,
                  fallbackName: widget.item.name,
                  arabicFontFamily: widget.arabicFontFamily,
                  isBoldArabic: widget.isBoldArabic,
                  highlightDivine: widget.highlightDivine,
                ),
        ),
      ),
    );
  }
}

class _ArabicCalligraphyFitBox extends StatelessWidget {
  final String arabicText;
  final String fallbackName;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool highlightDivine;

  const _ArabicCalligraphyFitBox({
    super.key,
    required this.arabicText,
    required this.fallbackName,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.highlightDivine,
  });

  @override
  Widget build(BuildContext context) {
    final trimmedArabic = arabicText.trim();
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 120;
        final topPad = constraints.maxHeight < 95 ? 6.0 : (isCompact ? 8.0 : 12.0);
        return Padding(
          padding: EdgeInsets.fromLTRB(18, topPad, 18, 4),
          child: LayoutBuilder(
            builder: (_, inner) => _FittedArabicContent(
              inner: inner,
              trimmedArabic: trimmedArabic,
              fallbackName: fallbackName,
              arabicFontFamily: arabicFontFamily,
              isBoldArabic: isBoldArabic,
              highlightDivine: highlightDivine,
            ),
          ),
        );
      },
    );
  }
}

class _FittedArabicContent extends StatelessWidget {
  final BoxConstraints inner;
  final String trimmedArabic;
  final String fallbackName;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool highlightDivine;

  const _FittedArabicContent({
    required this.inner,
    required this.trimmedArabic,
    required this.fallbackName,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.highlightDivine,
  });

  ({int maxLines, double maxFontSize}) _resolveMetrics(double availH) {
    final wordCount = trimmedArabic
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    final len = trimmedArabic.length;
    if (len <= 28 && wordCount <= 3) {
      return (maxLines: 1, maxFontSize: (availH * 0.46).clamp(30.0, 56.0));
    }
    if (len <= 52) {
      return (maxLines: 2, maxFontSize: (availH * 0.34).clamp(26.0, 44.0));
    }
    if (len <= 105) {
      return (maxLines: 3, maxFontSize: (availH * 0.28).clamp(22.0, 36.0));
    }
    return (maxLines: 5, maxFontSize: (availH * 0.24).clamp(18.0, 30.0));
  }

  double _resolveBestArabicFontSize({
    required double maxWidth,
    required double maxHeight,
    required int maxLines,
    required double maxFontSize,
    required TextScaler textScaler,
  }) {
    const minFontSize = 14.0;
    final upper = maxFontSize < minFontSize ? minFontSize : maxFontSize;
    final formattedText = QuranWordHighlighter.formatArabicTextForFont(
      trimmedArabic,
      arabicFontFamily,
    );
    final measureWidth = (maxWidth - 4).clamp(1.0, double.infinity);
    final measureHeight = (maxHeight - 4).clamp(1.0, double.infinity);

    var low = minFontSize;
    var high = upper;
    var best = minFontSize;
    for (var i = 0; i < 8; i++) {
      final mid = (low + high) * 0.5;
      final tp = TextPainter(
        text: TextSpan(
          text: formattedText,
          style: TextStyle(
            fontFamily: arabicFontFamily,
            fontSize: mid,
            fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
            height: 1.42,
            letterSpacing: -0.1,
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
        maxLines: maxLines,
        textScaler: textScaler,
      );
      var fits = false;
      try {
        tp.layout(maxWidth: measureWidth);
        fits = !tp.didExceedMaxLines &&
            tp.height <= measureHeight &&
            tp.width <= (maxWidth - 3.5);
      } finally {
        tp.dispose();
      }
      if (fits) {
        best = mid;
        low = mid;
      } else {
        high = mid;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final availW = inner.maxWidth;
    final availH = inner.maxHeight;
    if (availW <= 0 || availH <= 0) return const SizedBox.shrink();

    if (trimmedArabic.isEmpty) {
      return Center(
        child: Text(
          fallbackName,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: (availH * 0.22).clamp(18.0, 28.0),
            fontWeight: FontWeight.w700,
            color: colors.zikirArabicColor,
          ),
        ),
      );
    }

    final metrics = _resolveMetrics(availH);
    final fontSize = _resolveBestArabicFontSize(
      maxWidth: availW,
      maxHeight: availH,
      maxLines: metrics.maxLines,
      maxFontSize: metrics.maxFontSize,
      textScaler: MediaQuery.textScalerOf(context),
    );
    final richText = Text.rich(
      TextSpan(
        children: QuranWordHighlighter.buildHighlightedSpans(
          rawText: trimmedArabic,
          baseStyle: TextStyle(
            fontFamily: arabicFontFamily,
            fontSize: fontSize,
            fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
            height: 1.42,
            letterSpacing: -0.1,
            color: colors.zikirArabicColor,
          ),
          isDark: isDark,
          enabled: highlightDivine,
          fontFamily: arabicFontFamily,
          isBold: isBoldArabic,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: metrics.maxLines,
      overflow: TextOverflow.ellipsis,
    );
    return Center(
      child: metrics.maxLines == 1
          ? FittedBox(fit: BoxFit.scaleDown, child: richText)
          : richText,
    );
  }
}

class _ZikirDescriptionView extends StatelessWidget {
  final String description;

  const _ZikirDescriptionView({super.key, required this.description});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 120;
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, isCompact ? 8 : 12, 18, 6),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - (isCompact ? 14 : 18))
                  .clamp(0.0, double.infinity),
            ),
            child: Center(
              child: Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 12.0 : 13.0,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                  color: colors.primaryText.withValues(alpha: isDark ? 0.90 : 0.86),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
