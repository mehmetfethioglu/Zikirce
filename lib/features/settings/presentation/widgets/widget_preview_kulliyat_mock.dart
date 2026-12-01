import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../kuran/data/islamic_bookshelf_models.dart';

/// 10. Külliyat & Okuma Rafı (4x2 / 2x2) önizleme mock'u.
class KulliyatBookshelfWidgetMock extends ConsumerWidget {
  final AppThemeColors colors;
  final bool isDark;
  final AppLocalizations l10n;

  const KulliyatBookshelfWidgetMock({
    super.key,
    required this.colors,
    required this.isDark,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeBook = ref.watch(
      islamicBookshelfProvider.select((books) {
        final visible = books.where((b) => b.isVisible).toList();
        final list = visible.isNotEmpty ? visible : books;
        final started = list.where((b) => b.hasStartedReading);
        return started.isNotEmpty ? started.first : list.first;
      }),
    );
    final topShelfBooks = ref.watch(
      islamicBookshelfProvider.select((books) {
        final visible = books.where((b) => b.isVisible).toList();
        final list = visible.isNotEmpty ? visible : books;
        return list.take(6).toList();
      }),
    );
    final startedCount = ref.watch(
      islamicBookshelfProvider.select((b) => b.where((x) => x.hasStartedReading).length),
    );
    final totalCount = ref.watch(
      islamicBookshelfProvider.select((b) => b.where((x) => x.isVisible).length),
    );
    final bookmarksCount = ref.watch(
      islamicBookAnnotationsProvider.select((s) => s.bookmarks.length),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0A0E0D) : const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: isDark ? 0.35 : 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 11,
            child: _KulliyatMiniShelfColumn(
              colors: colors,
              l10n: l10n,
              activeBook: activeBook,
              shelfBooks: topShelfBooks,
              startedCount: startedCount,
              totalCount: totalCount,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 12,
            child: _KulliyatActiveBookSummary(
              colors: colors,
              isDark: isDark,
              l10n: l10n,
              activeBook: activeBook,
              bookmarksCount: bookmarksCount,
            ),
          ),
        ],
      ),
    );
  }
}

class _KulliyatMiniShelfColumn extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final IslamicShelfBook activeBook;
  final List<IslamicShelfBook> shelfBooks;
  final int startedCount;
  final int totalCount;

  const _KulliyatMiniShelfColumn({
    required this.colors,
    required this.l10n,
    required this.activeBook,
    required this.shelfBooks,
    required this.startedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.isTurkish ? 'KÜLLİYAT RAFI' : 'BOOKSHELF',
              style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.4),
            ),
            Text(
              '$startedCount/$totalCount',
              style: TextStyle(color: colors.secondaryTextAlt, fontSize: 9, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 78,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const _KulliyatBrassBookend(),
              const SizedBox(width: 2),
              ...shelfBooks.map((book) => _KulliyatMiniBookSpine(book: book, isCurrent: book.id == activeBook.id)),
              const SizedBox(width: 2),
              const _KulliyatBrassBookend(),
            ],
          ),
        ),
        Container(
          height: 7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: const LinearGradient(
              colors: [Color(0xFF5E3A1E), Color(0xFF3B2311)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            border: const Border(top: BorderSide(color: Color(0x88D4AF37), width: 0.8)),
          ),
        ),
      ],
    );
  }
}

class _KulliyatBrassBookend extends StatelessWidget {
  const _KulliyatBrassBookend();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1.5),
        gradient: const LinearGradient(
          colors: [Color(0xFFD4AF37), Color(0xFF8A6621)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }
}

class _KulliyatMiniBookSpine extends StatelessWidget {
  final IslamicShelfBook book;
  final bool isCurrent;

  const _KulliyatMiniBookSpine({required this.book, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    final pal = book.palette;
    return Expanded(
      child: Container(
        height: isCurrent ? 76 : 70,
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [pal.primaryLeather, pal.spineColor],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: isCurrent ? pal.goldAccent : pal.goldAccent.withValues(alpha: 0.28),
            width: isCurrent ? 1.1 : 0.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(height: 2, margin: const EdgeInsets.only(top: 4), color: pal.goldAccent.withValues(alpha: 0.85)),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(shape: BoxShape.circle, color: pal.goldAccent.withValues(alpha: isCurrent ? 0.95 : 0.45)),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('%${book.progressPercent}', style: const TextStyle(color: Color(0xFFFDF8EE), fontSize: 6.5, fontWeight: FontWeight.bold), maxLines: 1),
                Container(height: 2, margin: const EdgeInsets.only(top: 2, bottom: 3), color: pal.goldAccent.withValues(alpha: 0.85)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KulliyatActiveBookSummary extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final AppLocalizations l10n;
  final IslamicShelfBook activeBook;
  final int bookmarksCount;

  const _KulliyatActiveBookSummary({
    required this.colors,
    required this.isDark,
    required this.l10n,
    required this.activeBook,
    required this.bookmarksCount,
  });

  @override
  Widget build(BuildContext context) {
    final pal = activeBook.palette;
    final unitLabel = activeBook.category == IslamicBookCategory.tafseer ? 'Âyet' : 'Sayfa';
    final progressPct = activeBook.progressPercent;
    final progressFraction = (progressPct / 100.0).clamp(0.04, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: pal.primaryLeather, shape: BoxShape.circle, border: Border.all(color: pal.goldAccent, width: 1)),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(activeBook.category.label, style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 9, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (bookmarksCount > 0) ...[
              const Icon(Icons.bookmark_rounded, color: Color(0xFFD4AF37), size: 10),
              const SizedBox(width: 2),
              Text('$bookmarksCount', style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 9, fontWeight: FontWeight.bold)),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(activeBook.shortTitle, style: TextStyle(color: colors.primaryText, fontSize: 13, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(activeBook.author, style: TextStyle(color: colors.secondaryTextAlt, fontSize: 9.5), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$unitLabel ${activeBook.currentPage} / ${activeBook.totalPages}', style: TextStyle(color: colors.primaryText, fontSize: 9.5, fontWeight: FontWeight.w600)),
            Text('%$progressPct', style: const TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 5,
            child: Stack(
              children: [
                Container(color: isDark ? const Color(0xFF1F2421) : const Color(0xFFEAE3D5)),
                FractionallySizedBox(
                  widthFactor: progressFraction,
                  child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [pal.goldAccent, const Color(0xFF10B981)]))),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [pal.primaryLeather, pal.secondaryLeather]),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: pal.goldAccent.withValues(alpha: 0.55), width: 0.8),
          ),
          child: Row(
            children: [
              Icon(Icons.menu_book_rounded, color: pal.goldAccent, size: 11),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  l10n.isTurkish ? 'Okumaya Devam Et' : 'Continue Reading',
                  style: const TextStyle(color: Color(0xFFFDF8EE), fontSize: 9.5, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFFDF8EE), size: 13),
            ],
          ),
        ),
      ],
    );
  }
}
