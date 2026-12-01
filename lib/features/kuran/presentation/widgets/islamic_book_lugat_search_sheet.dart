import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../data/risale_lugat_service.dart';

/// Risale-i Nur Büyük Lügati arama ve sayfa içi kelime vurgusu yönetim çekmecesi.
class RisaleLugatSearchSheet extends ConsumerStatefulWidget {
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final String initialQuery;
  final String arabicFontFamily;
  final ValueChanged<RisaleLugatEntry> onSelectEntry;
  final VoidCallback onOpenLugatBookOnShelf;

  const RisaleLugatSearchSheet({
    super.key,
    required this.book,
    required this.settings,
    required this.initialQuery,
    required this.arabicFontFamily,
    required this.onSelectEntry,
    required this.onOpenLugatBookOnShelf,
  });

  @override
  ConsumerState<RisaleLugatSearchSheet> createState() =>
      _RisaleLugatSearchSheetState();
}

class _RisaleLugatSearchSheetState extends ConsumerState<RisaleLugatSearchSheet> {
  late final TextEditingController _searchController;
  List<RisaleLugatEntry> _results = const <RisaleLugatEntry>[];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _results =
        RisaleLugatService.instance.searchEntries(widget.initialQuery, limit: 50);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _runSearch(String query) {
    final found = RisaleLugatService.instance.searchEntries(query, limit: 50);
    if (!mounted) return;
    setState(() => _results = found);
  }

  void _clearSearch() {
    _searchController.clear();
    _runSearch('');
  }

  void _toggleLugatWords(bool enabled) {
    final current = ref.read(islamicBookReaderSettingsProvider);
    ref
        .read(islamicBookReaderSettingsProvider.notifier)
        .updateSettings(current.copyWith(showLugatWords: enabled));
  }

  @override
  Widget build(BuildContext context) {
    final (_, showLugatWords) = ref.watch(
      islamicBookReaderSettingsProvider.select((s) => (s.themeIndex, s.showLugatWords)),
    );
    final live = ref.read(islamicBookReaderSettingsProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.80,
      minChildSize: 0.50,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: live.backgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: live.accentColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: live.textColor.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(2)),
              ),
              _LugatSearchSheetHeader(
                showOpenBookAction: widget.book.id != 'book_rn_lugat',
                settings: live,
                onOpenLugatBookOnShelf: widget.onOpenLugatBookOnShelf,
              ),
              _LugatHighlightToggleCard(
                value: showLugatWords,
                settings: live,
                onChanged: _toggleLugatWords,
              ),
              _LugatSearchInputField(
                controller: _searchController,
                hasQuery: _searchController.text.isNotEmpty,
                settings: live,
                onChanged: _runSearch,
                onClear: _clearSearch,
              ),
              Expanded(
                child: _results.isEmpty
                    ? Center(
                        child: Text(
                          'Aranan lafza uygun lügat maddesi bulunamadı.',
                          style: TextStyle(color: live.textColor.withValues(alpha: 0.65), fontSize: 13),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: _results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = _results[index];
                          return _LugatSearchResultTile(
                            entry: item,
                            settings: live,
                            arabicFontFamily: widget.arabicFontFamily,
                            onTap: () => widget.onSelectEntry(item),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LugatSearchSheetHeader extends StatelessWidget {
  final bool showOpenBookAction;
  final IslamicBookReaderSettings settings;
  final VoidCallback onOpenLugatBookOnShelf;

  const _LugatSearchSheetHeader({
    required this.showOpenBookAction,
    required this.settings,
    required this.onOpenLugatBookOnShelf,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = settings.textColor;
    final accentColor = settings.accentColor;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 14, 8),
      child: Row(
        children: [
          Icon(Icons.menu_book_rounded, color: accentColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Risale-i Nur Büyük Lügati', style: GoogleFonts.merriweather(fontSize: 15.5, fontWeight: FontWeight.w800, color: textColor)),
                Text('84.141 Osmanlıca – Türkçe Kelime, Terkip ve Külliyat Istılahı', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: textColor.withValues(alpha: 0.65))),
              ],
            ),
          ),
          if (showOpenBookAction)
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: accentColor,
                backgroundColor: accentColor.withValues(alpha: 0.12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: onOpenLugatBookOnShelf,
              icon: const Icon(Icons.auto_stories_rounded, size: 15),
              label: const Text('Kitabı Aç', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            ),
        ],
      ),
    );
  }
}

class _LugatHighlightToggleCard extends StatelessWidget {
  final bool value;
  final IslamicBookReaderSettings settings;
  final ValueChanged<bool> onChanged;

  const _LugatHighlightToggleCard({
    required this.value,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = settings.accentColor;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: settings.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accentColor.withValues(alpha: 0.24)),
        ),
        child: Row(
          children: [
            Icon(Icons.touch_app_rounded, size: 17, color: accentColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Okurken lügatteki kelimeleri belirt ve dokununca mânâ göster',
                style: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w600, color: settings.textColor),
              ),
            ),
            Switch.adaptive(value: value, activeThumbColor: accentColor, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _LugatSearchInputField extends StatelessWidget {
  final TextEditingController controller;
  final bool hasQuery;
  final IslamicBookReaderSettings settings;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _LugatSearchInputField({
    required this.controller,
    required this.hasQuery,
    required this.settings,
    required this.onChanged,
    required this.onClear,
  });

  OutlineInputBorder _border(Color color, {double width = 1.0}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final textColor = settings.textColor;
    final accentColor = settings.accentColor;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(color: textColor, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Kelime, terkip veya mânâ ara (örn: ubudiyet, tevekkül, ehadiyet)…',
          hintStyle: TextStyle(color: textColor.withValues(alpha: 0.45), fontSize: 12.5),
          prefixIcon: Icon(Icons.search_rounded, color: accentColor),
          suffixIcon: hasQuery
              ? IconButton(onPressed: onClear, icon: Icon(Icons.clear_rounded, size: 18, color: textColor.withValues(alpha: 0.6)))
              : null,
          filled: true,
          fillColor: settings.cardColor,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          border: _border(accentColor.withValues(alpha: 0.30)),
          enabledBorder: _border(accentColor.withValues(alpha: 0.25)),
          focusedBorder: _border(accentColor, width: 1.4),
        ),
      ),
    );
  }
}

class _LugatSearchResultTile extends StatelessWidget {
  final RisaleLugatEntry entry;
  final IslamicBookReaderSettings settings;
  final String arabicFontFamily;
  final VoidCallback onTap;

  const _LugatSearchResultTile({
    required this.entry,
    required this.settings,
    required this.arabicFontFamily,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = settings.accentColor;
    final textColor = settings.textColor;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: settings.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor.withValues(alpha: 0.22)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.headword,
                    style: GoogleFonts.merriweather(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: settings.isDarkTheme ? const Color(0xFFD4AF37) : accentColor,
                    ),
                  ),
                ),
                if (entry.ottomanScript.isNotEmpty)
                  QuranStyleArabicText(
                    text: entry.ottomanScript,
                    fontFamilyOverride: arabicFontFamily,
                    fontSize: 20,
                    height: 1.55,
                    boldOverride: true,
                    color: accentColor,
                    textAlign: TextAlign.right,
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              entry.definition,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.merriweather(fontSize: 12.8, height: 1.48, color: textColor.withValues(alpha: 0.88)),
            ),
          ],
        ),
      ),
    );
  }
}
