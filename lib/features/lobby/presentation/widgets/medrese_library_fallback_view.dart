import 'package:flutter/material.dart';

import '../../domain/medrese_library_models.dart';
import '../../world_25d/town_twilight_palette.dart';

/// 2D Flutter Seljuk bookshelf fallback rendered when WebGL3D is disabled
/// (headless widget tests or 2D fallback mode), mirroring the 3D shelf layout.
class MedreseLibraryFallbackView extends StatelessWidget {
  const MedreseLibraryFallbackView({
    super.key,
    required this.payload,
    required this.onShelfFocused,
    required this.onTapBook,
    required this.onTapLockedShelf,
  });

  final MedreseLibraryPayload payload;
  final ValueChanged<String> onShelfFocused;
  final void Function(MedreseLibraryShelfDto shelf, MedreseLibraryBookDto book) onTapBook;
  final ValueChanged<MedreseLibraryShelfDto> onTapLockedShelf;

  @override
  Widget build(BuildContext context) {
    final shelves = payload.shelves;
    if (shelves.isEmpty) {
      return const Center(
        child: Text(
          'Raf bulunamadı',
          style: TextStyle(color: TownTwilightPalette.hudTextMuted),
        ),
      );
    }

    final idx = payload.shelfIndexOf(payload.focusedPackId);
    final focused = shelves[idx];
    final prev = idx > 0 ? shelves[idx - 1] : null;
    final next = idx + 1 < shelves.length ? shelves[idx + 1] : null;
    final topPad = MediaQuery.paddingOf(context).top;
    final botPad = MediaQuery.paddingOf(context).bottom;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -180 && next != null) {
          onShelfFocused(next.packId);
        } else if (v > 180 && prev != null) {
          onShelfFocused(prev.packId);
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              TownTwilightPalette.courtyardTop,
              TownTwilightPalette.courtyardMid,
              TownTwilightPalette.courtyardBottom,
            ],
          ),
        ),
        padding: EdgeInsets.fromLTRB(16, topPad + 76, 16, botPad + 148),
        child: Column(
          children: [
            if (prev != null)
              _NeighborShelfStrip(
                shelf: prev,
                index: idx - 1,
                total: shelves.length,
                onTap: () => onShelfFocused(prev.packId),
              ),
            const Spacer(),
            _FocusedWoodenShelf(
              shelf: focused,
              shelfIndex: idx,
              totalShelves: shelves.length,
              onTapBook: (b) => onTapBook(focused, b),
              onTapLockedShelf: () => onTapLockedShelf(focused),
            ),
            const Spacer(),
            if (next != null)
              _NeighborShelfStrip(
                shelf: next,
                index: idx + 1,
                total: shelves.length,
                onTap: () => onShelfFocused(next.packId),
              ),
          ],
        ),
      ),
    );
  }
}

class _NeighborShelfStrip extends StatelessWidget {
  const _NeighborShelfStrip({
    required this.shelf,
    required this.index,
    required this.total,
    required this.onTap,
  });

  final MedreseLibraryShelfDto shelf;
  final int index;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF28180F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: TownTwilightPalette.gold.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              shelf.unlocked ? Icons.auto_stories_rounded : Icons.lock_rounded,
              size: 16,
              color: TownTwilightPalette.goldSoft.withValues(alpha: 0.72),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Raf ${index + 1}/$total • ${shelf.title} (${shelf.medreseShortName})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: TownTwilightPalette.hudTextMuted.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusedWoodenShelf extends StatelessWidget {
  const _FocusedWoodenShelf({
    required this.shelf,
    required this.shelfIndex,
    required this.totalShelves,
    required this.onTapBook,
    required this.onTapLockedShelf,
  });

  final MedreseLibraryShelfDto shelf;
  final int shelfIndex;
  final int totalShelves;
  final ValueChanged<MedreseLibraryBookDto> onTapBook;
  final VoidCallback onTapLockedShelf;

  @override
  Widget build(BuildContext context) {
    final leatherColor = _parseColor(shelf.accentHex);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2E1B10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF6B4326), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66050D10),
            offset: Offset(0, 8),
            blurRadius: 18,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF1F1108),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: TownTwilightPalette.gold.withValues(alpha: 0.65)),
            ),
            child: Text(
              '${shelfIndex + 1}/$totalShelves • ${shelf.title.toUpperCase()} (${shelf.books.length} Oturum Kitabı)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: TownTwilightPalette.goldSoft,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!shelf.unlocked)
            InkWell(
              onTap: onTapLockedShelf,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 128,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xAA0C1A20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TownTwilightPalette.gold),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_rounded, color: TownTwilightPalette.gold, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      '${shelf.price} Akçe ile Eser Rafını Aç',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: TownTwilightPalette.hudText,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: shelf.books.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _BookSpineTile(
                  book: shelf.books[i],
                  leatherColor: leatherColor,
                  onTap: () => onTapBook(shelf.books[i]),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: const Color(0xFF56341E),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }

  static Color _parseColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return TownTwilightPalette.emerald;
    return Color(0xFF000000 | value);
  }
}

class _BookSpineTile extends StatelessWidget {
  const _BookSpineTile({
    required this.book,
    required this.leatherColor,
    required this.onTap,
  });

  final MedreseLibraryBookDto book;
  final Color leatherColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = book.unlocked ? leatherColor : const Color(0xFF1E292E);
    return Semantics(
      label: 'Oturum ${book.sessionNumber}, ${book.earnedStars} yıldız',
      button: true,
      excludeSemantics: true,
      child: InkWell(
        key: Key('medrese_book_${book.sessionNumber}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Transform.translate(
          offset: Offset(0, book.isCurrent ? -8 : 0),
          child: Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: book.isCurrent
                    ? TownTwilightPalette.goldSoft
                    : TownTwilightPalette.gold.withValues(alpha: 0.45),
                width: book.isCurrent ? 2.0 : 1.0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${book.sessionNumber}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: book.unlocked
                        ? TownTwilightPalette.goldSoft
                        : TownTwilightPalette.hudTextMuted,
                  ),
                ),
                if (!book.unlocked)
                  const Icon(
                    Icons.lock_rounded,
                    size: 16,
                    color: TownTwilightPalette.hudTextMuted,
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var s = 0; s < 3; s++)
                        Icon(
                          s < book.earnedStars ? Icons.star_rounded : Icons.star_border_rounded,
                          size: 12,
                          color: TownTwilightPalette.goldSoft,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
