import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/islamic_bookshelf_models.dart';

/// Külliyat kitap okuyucu üst araç çubuğu (Başlık, sayfa alt başlığı ve eylemler).
class IslamicBookReaderAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final IslamicShelfBook book;
  final String pageCounterSubtitle;
  final IslamicBookReaderSettings settings;
  final bool isBookmarked;
  final int bookHighlightsCount;
  final bool canDisplayRahleSpread;
  final bool isRahleActive;
  final VoidCallback onBack;
  final VoidCallback onToggleRahle;
  final VoidCallback onOpenLugatSearch;
  final VoidCallback onToggleBookmark;
  final VoidCallback onOpenAnnotations;
  final VoidCallback onOpenToc;
  final VoidCallback onOpenSettings;

  const IslamicBookReaderAppBar({
    super.key,
    required this.book,
    required this.pageCounterSubtitle,
    required this.settings,
    required this.isBookmarked,
    required this.bookHighlightsCount,
    required this.canDisplayRahleSpread,
    required this.isRahleActive,
    required this.onBack,
    required this.onToggleRahle,
    required this.onOpenLugatSearch,
    required this.onToggleBookmark,
    required this.onOpenAnnotations,
    required this.onOpenToc,
    required this.onOpenSettings,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final bgColor = settings.backgroundColor;
    final textColor = settings.textColor;
    final accentColor = settings.accentColor;

    return AppBar(
      backgroundColor: bgColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_ios_new_rounded,
          color: textColor,
          size: 19,
        ),
        onPressed: onBack,
      ),
      titleSpacing: 0,
      title: _AppBarTitleColumn(
        title: book.shortTitle,
        subtitle: pageCounterSubtitle,
        textColor: textColor,
        accentColor: accentColor,
      ),
      actions: [
        if (canDisplayRahleSpread)
          IconButton(
            tooltip: isRahleActive
                ? 'Normal Sayfa Görünümüne Dön'
                : 'Rahlede Açık Kitap (Çift Sayfa Görünümü)',
            onPressed: onToggleRahle,
            icon: Icon(
              Icons.import_contacts_rounded,
              color: isRahleActive ? accentColor : textColor,
              size: 21,
            ),
          ),
        IconButton(
          tooltip: 'Risale-i Nur Lügati Sözlüğü',
          onPressed: onOpenLugatSearch,
          icon: Icon(
            Icons.menu_book_rounded,
            color: settings.showLugatWords ? accentColor : textColor,
            size: 21,
          ),
        ),
        IconButton(
          tooltip: isBookmarked ? 'Ayracı Kaldır' : 'Bu Sayfaya Ayraç Koy',
          onPressed: onToggleBookmark,
          icon: Icon(
            isBookmarked
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            color: isBookmarked ? accentColor : textColor,
            size: 22,
          ),
        ),
        _AnnotationsActionButton(
          count: bookHighlightsCount,
          textColor: textColor,
          accentColor: accentColor,
          onPressed: onOpenAnnotations,
        ),
        IconButton(
          tooltip: 'İçindekiler & Bölüm Seç',
          onPressed: onOpenToc,
          icon: Icon(
            Icons.format_list_bulleted_rounded,
            color: textColor,
            size: 21,
          ),
        ),
        _ReaderSettingsAaButton(
          accentColor: accentColor,
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}

class _AppBarTitleColumn extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color textColor;
  final Color accentColor;

  const _AppBarTitleColumn({
    required this.title,
    required this.subtitle,
    required this.textColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.merriweather(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10.8,
            fontWeight: FontWeight.w600,
            color: accentColor,
          ),
        ),
      ],
    );
  }
}

class _AnnotationsActionButton extends StatelessWidget {
  final int count;
  final Color textColor;
  final Color accentColor;
  final VoidCallback onPressed;

  const _AnnotationsActionButton({
    required this.count,
    required this.textColor,
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        IconButton(
          tooltip: 'Ayraçlar & Vurgulamalar',
          onPressed: onPressed,
          icon: Icon(
            Icons.collections_bookmark_outlined,
            color: textColor,
            size: 20,
          ),
        ),
        if (count > 0)
          Positioned(
            right: 6,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReaderSettingsAaButton extends StatelessWidget {
  final Color accentColor;
  final VoidCallback onTap;

  const _ReaderSettingsAaButton({
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accentColor.withValues(alpha: 0.35)),
          ),
          child: Text(
            'Aa',
            style: GoogleFonts.merriweather(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
        ),
      ),
    );
  }
}

/// Alt hızlı sayfa / âyet geçiş kaydırıcısı.
class IslamicBookReaderBottomBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onJumpToPage;

  const IslamicBookReaderBottomBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.settings,
    required this.onChanged,
    required this.onJumpToPage,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = settings.textColor;
    final accentColor = settings.accentColor;
    final subColor = textColor.withValues(alpha: 0.62);
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final clampedPage = currentPage.clamp(1, safeTotal);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      decoration: BoxDecoration(
        color: settings.cardColor,
        border: Border(
          top: BorderSide(color: accentColor.withValues(alpha: 0.18)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed:
                  clampedPage > 1 ? () => onJumpToPage(clampedPage - 1) : null,
              icon: Icon(
                Icons.chevron_left_rounded,
                color: clampedPage > 1 ? textColor : subColor,
              ),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                ),
                child: Slider(
                  value: clampedPage.toDouble(),
                  min: 1,
                  max: safeTotal.toDouble(),
                  activeColor: accentColor,
                  inactiveColor: accentColor.withValues(alpha: 0.2),
                  onChanged: (v) => onChanged(v.round()),
                  onChangeEnd: (v) => onJumpToPage(v.round()),
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: clampedPage < safeTotal
                  ? () => onJumpToPage(clampedPage + 1)
                  : null,
              icon: Icon(
                Icons.chevron_right_rounded,
                color: clampedPage < safeTotal ? textColor : subColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
