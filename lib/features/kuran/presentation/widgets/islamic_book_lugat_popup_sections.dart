import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../data/risale_lugat_service.dart';

/// Lügat kelime popup'ının üst tezhip şeridi, lafız başlığı ve Osmanlıca hat rozeti.
class LugatPopupHeader extends StatelessWidget {
  final RisaleLugatEntry entry;
  final String surfaceText;
  final String arabicFontFamily;
  final bool isDark;
  final Color cardColor;
  final Color textColor;
  final Color goldColor;
  final VoidCallback onClose;

  const LugatPopupHeader({
    super.key,
    required this.entry,
    required this.surfaceText,
    required this.arabicFontFamily,
    required this.isDark,
    required this.cardColor,
    required this.textColor,
    this.goldColor = const Color(0xFFD4AF37),
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final cleanSurface = surfaceText.trim();
    final showSurface = cleanSurface.isNotEmpty && cleanSurface.toLowerCase() != entry.headword.toLowerCase();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LugatTezhipBanner(isDark: isDark, goldColor: goldColor, onClose: onClose),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.headword, style: GoogleFonts.merriweather(fontSize: 20, fontWeight: FontWeight.w900, color: textColor)),
                    if (showSurface) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: goldColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: goldColor.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          'Metindeki Lafız: “$cleanSurface”',
                          style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: isDark ? goldColor : const Color(0xFF7A4B1E)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (entry.ottomanScript.isNotEmpty) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: goldColor.withValues(alpha: 0.45)),
                  ),
                  child: QuranStyleArabicText(
                    text: entry.ottomanScript,
                    fontFamilyOverride: arabicFontFamily,
                    fontSize: 24,
                    height: 1.6,
                    boldOverride: true,
                    color: isDark ? goldColor : const Color(0xFF5A3514),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ],
          ),
        ),
        Divider(height: 1, indent: 18, endIndent: 18, color: goldColor.withValues(alpha: 0.22)),
      ],
    );
  }
}

class _LugatTezhipBanner extends StatelessWidget {
  final bool isDark;
  final Color goldColor;
  final VoidCallback onClose;

  const _LugatTezhipBanner({required this.isDark, required this.goldColor, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark ? const [Color(0xFF103327), Color(0xFF1A2622)] : const [Color(0xFF2C1E14), Color(0xFF422C1D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22.5)),
        border: Border(bottom: BorderSide(color: goldColor.withValues(alpha: 0.40))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: goldColor.withValues(alpha: 0.18), shape: BoxShape.circle, border: Border.all(color: goldColor.withValues(alpha: 0.55))),
            child: Icon(Icons.menu_book_rounded, size: 16, color: goldColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('RİSALE-İ NUR BÜYÜK LÜGATİ', style: GoogleFonts.plusJakartaSans(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.9, color: goldColor)),
                Text('Osmanlıca – Türkçe Külliyat Sözlüğü', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFFFDF8EE).withValues(alpha: 0.78))),
              ],
            ),
          ),
          IconButton(visualDensity: VisualDensity.compact, onPressed: onClose, icon: const Icon(Icons.close_rounded, color: Color(0xFFFDF8EE), size: 20)),
        ],
      ),
    );
  }
}

/// Lügat maddesinin numaralı Türkçe mânâ kartlarını listeleyen bölüm.
class LugatPopupMeaningsSection extends StatelessWidget {
  final List<String> bullets;
  final bool isDark;
  final Color cardColor;
  final Color textColor;
  final Color goldColor;

  const LugatPopupMeaningsSection({
    super.key,
    required this.bullets,
    required this.isDark,
    required this.cardColor,
    required this.textColor,
    this.goldColor = const Color(0xFFD4AF37),
  });

  @override
  Widget build(BuildContext context) {
    final showIndex = bullets.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(bullets.length, (idx) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: goldColor.withValues(alpha: 0.22)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showIndex)
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    margin: const EdgeInsets.only(right: 10, top: 1),
                    decoration: BoxDecoration(
                      color: goldColor.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: goldColor.withValues(alpha: 0.55)),
                    ),
                    child: Text(
                      '${idx + 1}',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: isDark ? goldColor : const Color(0xFF6B3F16)),
                    ),
                  ),
                Expanded(
                  child: Text(
                    bullets[idx],
                    style: GoogleFonts.merriweather(fontSize: 14.2, height: 1.58, color: textColor),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Risale-i Nur iktibası ve varsa misal metnini gösteren bölüm.
class LugatPopupQuoteAndMetaSection extends StatelessWidget {
  final String? risaleQuote;
  final bool isDark;
  final Color subColor;
  final Color goldColor;

  const LugatPopupQuoteAndMetaSection({
    super.key,
    required this.risaleQuote,
    required this.isDark,
    required this.subColor,
    this.goldColor = const Color(0xFFD4AF37),
  });

  @override
  Widget build(BuildContext context) {
    final quote = risaleQuote?.trim() ?? '';
    if (quote.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: goldColor.withValues(alpha: isDark ? 0.12 : 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: goldColor.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.format_quote_rounded, size: 16, color: goldColor),
                const SizedBox(width: 5),
                Text(
                  'Risale-i Nur’dan İktibas / Misal',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: isDark ? goldColor : const Color(0xFF6B3F16)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              quote,
              style: GoogleFonts.merriweather(fontSize: 12.8, fontStyle: FontStyle.italic, height: 1.52, color: subColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kopyala, Paylaş ve Lügatte Ara aksiyonlarını sunan alt şerit.
class LugatPopupActionFooter extends StatelessWidget {
  final RisaleLugatEntry entry;
  final Color cardColor;
  final Color textColor;
  final Color goldColor;
  final VoidCallback onShareWord;
  final ValueChanged<String> onOpenFullSearch;

  const LugatPopupActionFooter({
    super.key,
    required this.entry,
    required this.cardColor,
    required this.textColor,
    this.goldColor = const Color(0xFFD4AF37),
    required this.onShareWord,
    required this.onOpenFullSearch,
  });

  ButtonStyle _outlinedActionStyle() => OutlinedButton.styleFrom(
        foregroundColor: textColor,
        side: BorderSide(color: goldColor.withValues(alpha: 0.42)),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      );

  void _copyDefinition(BuildContext context) {
    HapticFeedback.lightImpact();
    final ottoman = entry.ottomanScript.isNotEmpty ? ' (${entry.ottomanScript})' : '';
    Clipboard.setData(
      ClipboardData(text: '${entry.headword}$ottoman: ${entry.definition}\n— Risale-i Nur Lügati'),
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('“${entry.headword}” lügat mânâsı panoya kopyalandı.'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final outlinedStyle = _outlinedActionStyle();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: cardColor.withValues(alpha: 0.75),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22.5)),
        border: Border(top: BorderSide(color: goldColor.withValues(alpha: 0.22))),
      ),
      child: Row(
        children: [
          OutlinedButton.icon(
            style: outlinedStyle,
            onPressed: () => _copyDefinition(context),
            icon: const Icon(Icons.copy_rounded, size: 14),
            label: const Text('Kopyala', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: outlinedStyle,
            onPressed: onShareWord,
            icon: const Icon(Icons.ios_share_rounded, size: 14),
            label: const Text('Paylaş', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
          const Spacer(),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: goldColor,
              foregroundColor: const Color(0xFF1F160E),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            onPressed: () => onOpenFullSearch(entry.headword),
            icon: const Icon(Icons.search_rounded, size: 15),
            label: const Text('Lügatte Ara', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
