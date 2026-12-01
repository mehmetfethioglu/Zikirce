import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/islamic_bookshelf_models.dart';

class TahrirClassicalSpineShelf extends StatelessWidget {
  final List<IslamicShelfBook> books;
  final bool isDark;
  final ValueChanged<IslamicShelfBook> onTapBook;
  final ValueChanged<IslamicShelfBook> onLongPressBook;

  const TahrirClassicalSpineShelf({
    super.key,
    required this.books,
    required this.isDark,
    required this.onTapBook,
    required this.onLongPressBook,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 152,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _WoodenPlankBar(isDark: isDark, height: 20),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 15,
            top: 0,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const _BrassBookendWidget(isLeft: true),
                  ...books.asMap().entries.map((entry) {
                    final book = entry.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.8),
                      child: _BookSpineWidget(
                        book: book,
                        index: entry.key,
                        onTap: () => onTapBook(book),
                        onLongPress: () => onLongPressBook(book),
                      ),
                    );
                  }),
                  const _BrassBookendWidget(isLeft: false),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookSpineWidget extends StatelessWidget {
  final IslamicShelfBook book;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _BookSpineWidget({
    required this.book,
    required this.index,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final palette = book.palette;
    final spineHeight = 125.0 + (index % 2) * 6.0;
    final spineWidth = 39.5 + (index % 3) * 2.5;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: spineWidth,
        height: spineHeight,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              palette.secondaryLeather,
              palette.primaryLeather,
              palette.spineColor,
            ],
            stops: const [0.0, 0.48, 1.0],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(4),
            bottomLeft: Radius.circular(2),
            bottomRight: Radius.circular(2),
          ),
          border: Border.all(
            color: palette.goldAccent.withValues(alpha: 0.45),
            width: 0.85,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.34),
              blurRadius: 5,
              offset: const Offset(2, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 5),
            Container(
              height: 1.4,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              color: palette.goldAccent.withValues(alpha: 0.72),
            ),
            const SizedBox(height: 2),
            Container(
              height: 0.8,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: palette.goldAccent.withValues(alpha: 0.42),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Center(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      book.shortTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.merriweather(
                        fontSize: 9.6,
                        fontWeight: FontWeight.w700,
                        color: palette.textColor,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              height: 1.1,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              color: palette.goldAccent.withValues(alpha: 0.65),
            ),
            _BookSpineProgressFooter(book: book, palette: palette),
          ],
        ),
      ),
    );
  }
}

class _BookSpineProgressFooter extends StatelessWidget {
  final IslamicShelfBook book;
  final BookCoverPalette palette;

  const _BookSpineProgressFooter({required this.book, required this.palette});

  @override
  Widget build(BuildContext context) {
    final pct = book.progressPercent;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.32),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(2),
          bottomRight: Radius.circular(2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '%$pct',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 8.6,
              fontWeight: FontWeight.w800,
              color: pct > 0
                  ? palette.goldAccent
                  : palette.textColor.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: book.progressFraction,
                minHeight: 2.0,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(palette.goldAccent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrassBookendWidget extends StatelessWidget {
  final bool isLeft;

  const _BrassBookendWidget({required this.isLeft});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 11,
      height: 65,
      margin: EdgeInsets.only(left: isLeft ? 2 : 3, right: isLeft ? 3 : 2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE6C76E), Color(0xFFB5892E), Color(0xFF7D5A16)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isLeft ? 8 : 2),
          topRight: Radius.circular(isLeft ? 2 : 8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

class _WoodenPlankBar extends StatelessWidget {
  final bool isDark;
  final double height;

  const _WoodenPlankBar({required this.isDark, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF5A3A22), Color(0xFF3E2615), Color(0xFF28170C)]
              : const [Color(0xFF8C5D38), Color(0xFF6B4223), Color(0xFF4A2C15)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.50 : 0.24),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          height: 2.0,
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFE5C158).withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}
