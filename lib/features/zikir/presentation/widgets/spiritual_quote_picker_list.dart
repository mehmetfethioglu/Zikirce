import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../domain/share_card_data_helper.dart';

class QuotePickerListView extends StatelessWidget {
  final bool isDark;
  final List<SpiritualQuote> quotes;
  final SpiritualQuote currentQuote;
  final ValueChanged<SpiritualQuote> onSelectQuote;

  const QuotePickerListView({
    super.key,
    required this.isDark,
    required this.quotes,
    required this.currentQuote,
    required this.onSelectQuote,
  });

  @override
  Widget build(BuildContext context) {
    if (quotes.isEmpty) {
      return Center(
        child: Text(
          'Arama kriterine uygun âyet veya hadis bulunamadı.',
          style: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: quotes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final quote = quotes[index];
        return _QuoteListItemCard(
          quote: quote,
          isSelected: quote == currentQuote,
          isDark: isDark,
          onTap: () => onSelectQuote(quote),
        );
      },
    );
  }
}

class _QuoteListItemCard extends StatelessWidget {
  final SpiritualQuote quote;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _QuoteListItemCard({
    required this.quote,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAyet = quote.type == SpiritualQuoteType.ayet;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.gold500.withValues(alpha: 0.14)
              : (isDark ? const Color(0xFF1A232E) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.gold500
                : (isDark ? Colors.white12 : const Color(0xFFE3D9C6)),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _QuoteItemHeaderBadge(
              isAyet: isAyet,
              isSelected: isSelected,
              isDark: isDark,
            ),
            if (quote.arabic != null && quote.arabic!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: QuranStyleArabicText(
                  text: quote.arabic!,
                  fontSize: 20,
                  height: 1.9,
                  color: isDark
                      ? const Color(0xFFF5EFE6)
                      : const Color(0xFF2D2016),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '“${quote.text}”',
              style: GoogleFonts.playfairDisplay(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF382A1E),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              quote.source,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white60 : const Color(0xFF6B5848),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuoteItemHeaderBadge extends StatelessWidget {
  final bool isAyet;
  final bool isSelected;
  final bool isDark;

  const _QuoteItemHeaderBadge({
    required this.isAyet,
    required this.isSelected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isAyet
                ? const Color(0xFF2E6F52).withValues(alpha: 0.16)
                : AppColors.gold500.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isAyet ? '📖 Âyet-i Kerîme' : '📜 Hadîs-i Şerîf',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: isAyet
                  ? (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF2E6F52))
                  : (isDark ? AppColors.gold400 : const Color(0xFF92400E)),
            ),
          ),
        ),
        if (isSelected)
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.gold500,
            size: 18,
          ),
      ],
    );
  }
}
