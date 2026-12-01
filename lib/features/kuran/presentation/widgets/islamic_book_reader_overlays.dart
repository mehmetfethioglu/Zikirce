import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';

TextStyle _overlayTurkishFont(
  IslamicBookReaderSettings s, {
  required double size,
  FontWeight weight = FontWeight.w400,
}) =>
    switch (s.fontFamily) {
      'Lora' => GoogleFonts.lora(fontSize: size, fontWeight: weight, color: s.textColor, height: s.lineHeight),
      'Crimson Pro' => GoogleFonts.crimsonPro(fontSize: size + 1.0, fontWeight: weight, color: s.textColor, height: s.lineHeight),
      'Plus Jakarta Sans' => GoogleFonts.plusJakartaSans(fontSize: size - 0.5, fontWeight: weight, color: s.textColor, height: s.lineHeight),
      _ => GoogleFonts.merriweather(fontSize: size - 0.5, fontWeight: weight, color: s.textColor, height: s.lineHeight),
    };

/// Metin seçildiğinde altta beliren 4 renkli vurgulama, lügat ve paylaşım çubuğu.
class IslamicBookSelectionFloatingBar extends StatelessWidget {
  final IslamicBookReaderSettings settings;
  final String selectedText;
  final ValueChanged<int> onHighlight;
  final VoidCallback? onLugatLookup;
  final VoidCallback onShare;
  final VoidCallback onCopy;
  final VoidCallback? onClear;

  const IslamicBookSelectionFloatingBar({
    super.key,
    required this.settings,
    required this.selectedText,
    required this.onHighlight,
    this.onLugatLookup,
    required this.onShare,
    required this.onCopy,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    if (selectedText.trim().isEmpty) return const SizedBox.shrink();
    const gold = Color(0xFFD4AF37);
    final bg = settings.isDarkTheme ? const Color(0xFF1A2420) : const Color(0xFF231C16);

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      color: bg,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gold.withValues(alpha: 0.55)),
        ),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Vurgula:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFFDF8EE))),
                  const SizedBox(width: 8),
                  for (int cIdx = 0; cIdx < 4; cIdx++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => onHighlight(cIdx),
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: BookHighlightItem.badgeColorForIndex(cIdx),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.4),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onLugatLookup != null)
                    _CompactOverlayIconButton(tooltip: 'Lügat Mânâsı', icon: Icons.menu_book_rounded, color: gold, onPressed: onLugatLookup!),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: gold.withValues(alpha: 0.2),
                      foregroundColor: gold,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onShare,
                    icon: const Icon(Icons.ios_share_rounded, size: 14),
                    label: const Text('Paylaş', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 4),
                  _CompactOverlayIconButton(tooltip: 'Kopyala', icon: Icons.copy_rounded, color: Colors.white70, onPressed: onCopy),
                  if (onClear != null)
                    _CompactOverlayIconButton(tooltip: 'Seçimi Temizle', icon: Icons.close_rounded, color: Colors.white54, onPressed: onClear!),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactOverlayIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback onPressed;

  const _CompactOverlayIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    this.size = 17,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      padding: EdgeInsets.zero,
      tooltip: tooltip,
      icon: Icon(icon, color: color, size: size),
      onPressed: onPressed,
    );
  }
}

/// Külliyat veritabanı indirilirken gösterilen ilerleme kartı.
class IslamicBookDownloadProgressView extends StatelessWidget {
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final double progress;

  const IslamicBookDownloadProgressView({
    super.key,
    required this.book,
    required this.settings,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round().clamp(1, 99);
    final sizeLabel = IslamicBookCorpusService().getApproxSizeLabel(book.sourceKey);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: settings.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: settings.accentColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(value: progress > 0.05 ? progress : null, color: settings.accentColor),
              const SizedBox(height: 16),
              Text(
                '${book.title} Hazırlanıyor (%$pct)',
                textAlign: TextAlign.center,
                style: _overlayTurkishFont(settings, size: 15, weight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Tam hacimli eser veritabanı ($sizeLabel) çevrimdışı okuma için indiriliyor…',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: settings.textColor.withValues(alpha: 0.7)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Külliyat veritabanı indirilemediğinde gösterilen yeniden dene ekranı.
class IslamicBookDownloadErrorView extends StatelessWidget {
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final String? errorText;
  final VoidCallback onRetry;

  const IslamicBookDownloadErrorView({
    super.key,
    required this.book,
    required this.settings,
    required this.errorText,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 42, color: settings.accentColor),
            const SizedBox(height: 12),
            Text(
              errorText ?? '${book.shortTitle} yüklenemedi.',
              textAlign: TextAlign.center,
              style: _overlayTurkishFont(settings, size: 14),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: settings.accentColor),
              onPressed: onRetry,
              child: const Text('Tekrar Dene'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sayfa altındaki kullanıcı vurgulamaları (highlight) listesi.
class IslamicBookPageHighlightsFooter extends ConsumerWidget {
  final IslamicShelfBook book;
  final int pageNo;
  final IslamicBookReaderSettings settings;
  final TextStyle quoteTextStyle;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const IslamicBookPageHighlightsFooter({
    super.key,
    required this.book,
    required this.pageNo,
    required this.settings,
    required this.quoteTextStyle,
    required this.onShareHighlight,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allHighlights = ref.watch(islamicBookAnnotationsProvider.select((s) => s.highlights));
    final pageHighlights = allHighlights.where((h) => h.bookId == book.id && h.pageNumber == pageNo).toList();
    if (pageHighlights.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: settings.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: settings.accentColor.withValues(alpha: 0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.border_color_rounded, size: 14, color: settings.accentColor),
                const SizedBox(width: 6),
                Text(
                  'Bu Sayfadaki Vurgulamalarınız (${pageHighlights.length})',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w800, color: settings.accentColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final h in pageHighlights)
              _HighlightFooterTile(
                highlight: h,
                settings: settings,
                quoteTextStyle: quoteTextStyle,
                onShare: () => onShareHighlight(h),
                onDelete: () => ref.read(islamicBookAnnotationsProvider.notifier).removeHighlight(h.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _HighlightFooterTile extends StatelessWidget {
  final BookHighlightItem highlight;
  final IslamicBookReaderSettings settings;
  final TextStyle quoteTextStyle;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _HighlightFooterTile({
    required this.highlight,
    required this.settings,
    required this.quoteTextStyle,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: BookHighlightItem.colorForIndex(highlight.colorIndex, isDark: settings.isDarkTheme),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text('“${highlight.selectedText}”', style: quoteTextStyle)),
            _CompactOverlayIconButton(tooltip: 'Paylaş', icon: Icons.ios_share_rounded, color: settings.textColor, size: 16, onPressed: onShare),
            _CompactOverlayIconButton(tooltip: 'Sil', icon: Icons.close_rounded, color: settings.textColor.withValues(alpha: 0.65), size: 16, onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}
