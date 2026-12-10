import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../screens/mushaf_screen.dart';
import 'kulliyat_management_sheet.dart';
import 'tahrir_classical_spine_shelf.dart';

export 'kulliyat_management_sheet.dart' show KulliyatManagementAndSettingsSheet;

/// Külliyat Rafı (Tek Raflı, Arkaplansız, Minimalist Tahrir Klasik Sırt Rafı)
class TahrirBookshelfSection extends ConsumerWidget {
  final Color? primaryTextColor;
  final Color? secondaryTextColor;
  final Color? cardBg;
  final Color? borderStroke;
  final Color? accentColor;
  final bool? isDark;
  final void Function(BuildContext context, IslamicShelfBook book)? onOpenBook;

  const TahrirBookshelfSection({
    super.key,
    this.primaryTextColor,
    this.secondaryTextColor,
    this.cardBg,
    this.borderStroke,
    this.accentColor,
    this.isDark,
    this.onOpenBook,
  });

  void _openBook(BuildContext context, IslamicShelfBook book) {
    HapticFeedback.lightImpact();
    if (book.category == IslamicBookCategory.quran &&
        book.sourceKey == 'mushaf') {
      final startPage = book.hasStartedReading ? book.currentPage : 1;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MushafScreen(initialPage: startPage),
        ),
      );
      return;
    }
    onOpenBook?.call(context, book);
  }

  void _openUnifiedManagementSheet(
    BuildContext context,
    bool resolvedDark, {
    String? initialCustomizeBookId,
    int initialSection = 0,
  }) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KulliyatManagementAndSettingsSheet(
        isDark: resolvedDark,
        initialSection: initialSection,
        initialCustomizeBookId: initialCustomizeBookId,
        onOpenBook: (book) => _openBook(context, book),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedDark =
        isDark ?? (Theme.of(context).brightness == Brightness.dark);
    final resolvedPrimaryText = primaryTextColor ??
        (resolvedDark ? const Color(0xFFF3EFEA) : const Color(0xFF1E2923));
    final resolvedAccent = accentColor ?? const Color(0xFFD4AF37);
    final visibleBooks =
        ref.watch(islamicBookshelfProvider).where((b) => b.isVisible).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Külliyat',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: resolvedPrimaryText,
              ),
            ),
            TextButton(
              onPressed: () =>
                  _openUnifiedManagementSheet(context, resolvedDark),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: resolvedAccent.withValues(alpha: 0.10),
                foregroundColor: resolvedAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: resolvedAccent.withValues(alpha: 0.25),
                    width: 0.8,
                  ),
                ),
              ),
              child: Text(
                visibleBooks.isEmpty ? '+ Kitap Ekle' : '+ Ekle / Düzenle',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: resolvedAccent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (visibleBooks.isNotEmpty)
          TahrirClassicalSpineShelf(
            books: visibleBooks,
            isDark: resolvedDark,
            onTapBook: (b) => _openBook(context, b),
            onLongPressBook: (b) => _openUnifiedManagementSheet(
              context,
              resolvedDark,
              initialSection: 1,
              initialCustomizeBookId: b.id,
            ),
          )
        else
          _EmptyKulliyatShelfCard(
            isDark: resolvedDark,
            primaryText: resolvedPrimaryText,
            secondaryText: secondaryTextColor ??
                (resolvedDark
                    ? const Color(0xFFB5A992)
                    : const Color(0xFF5D6A63)),
            accentColor: resolvedAccent,
            onAddBook: () =>
                _openUnifiedManagementSheet(context, resolvedDark),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _EmptyKulliyatShelfCard extends StatelessWidget {
  final bool isDark;
  final Color primaryText;
  final Color secondaryText;
  final Color accentColor;
  final VoidCallback onAddBook;

  const _EmptyKulliyatShelfCard({
    required this.isDark,
    required this.primaryText,
    required this.secondaryText,
    required this.accentColor,
    required this.onAddBook,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2026) : const Color(0xFFFAF6EE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: isDark ? 0.28 : 0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_stories_outlined, color: accentColor, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kitaplığınız henüz boş',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Okumaya başladığınız veya eklediğiniz eserler burada rafınızda yerini alır.',
            style: TextStyle(fontSize: 11.5, color: secondaryText, height: 1.35),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            key: const Key('kulliyat_empty_add_book_btn'),
            onPressed: onAddBook,
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: isDark ? const Color(0xFF14181F) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text(
              '+ Kitaplığa Eser Ekle',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
