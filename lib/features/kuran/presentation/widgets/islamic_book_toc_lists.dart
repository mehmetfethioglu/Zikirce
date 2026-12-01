import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';

/// Meâl ve Tefsir kitapları için Sûre / Âyet İçindekiler listesi
class IslamicBookSurahAyahList extends StatefulWidget {
  final bool isTafseer;
  final String searchQuery;
  final ScrollController scrollController;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;

  const IslamicBookSurahAyahList({
    super.key,
    required this.isTafseer,
    required this.searchQuery,
    required this.scrollController,
    required this.settings,
    required this.onSelectPage,
  });

  @override
  State<IslamicBookSurahAyahList> createState() =>
      _IslamicBookSurahAyahListState();
}

class _IslamicBookSurahAyahListState extends State<IslamicBookSurahAyahList> {
  int? _expandedSurahIdForTafseer;

  @override
  Widget build(BuildContext context) {
    final query = widget.searchQuery;
    final surahs = SurahDataProvider.surahs.where((s) {
      if (query.isEmpty) return true;
      return s.name.toLowerCase().contains(query.toLowerCase()) ||
          s.id.toString() == query;
    }).toList();

    return ListView.separated(
      controller: widget.scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: surahs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final surah = surahs[idx];
        final isExpanded = _expandedSurahIdForTafseer == surah.id;
        return _SurahAyahTile(
          surah: surah,
          isTafseer: widget.isTafseer,
          isExpanded: isExpanded,
          settings: widget.settings,
          onSelectPage: widget.onSelectPage,
          onToggleExpand: () => setState(() {
            _expandedSurahIdForTafseer = isExpanded ? null : surah.id;
          }),
        );
      },
    );
  }
}

class _SurahAyahTile extends StatelessWidget {
  final SureItem surah;
  final bool isTafseer;
  final bool isExpanded;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onToggleExpand;

  const _SurahAyahTile({
    required this.surah,
    required this.isTafseer,
    required this.isExpanded,
    required this.settings,
    required this.onSelectPage,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    final accent = settings.accentColor;
    final textColor = settings.textColor;
    final targetPage = isTafseer
        ? QuranAyahPageMapper.toGlobalPage(surah.id, 1)
        : surah.startPage;

    return Container(
      decoration: BoxDecoration(
        color: settings.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          ListTile(
            title: Text(
              '${surah.id}. ${surah.name} Sûresi',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: textColor),
            ),
            subtitle: Text(
              isTafseer
                  ? '${surah.ayetSayisi} Âyet • Âyet Sayfası $targetPage'
                  : '${surah.ayetSayisi} Âyet • Sayfa ${surah.startPage}',
              style: TextStyle(fontSize: 11.5, color: textColor.withValues(alpha: 0.65)),
            ),
            trailing: isTafseer
                ? TextButton(
                    onPressed: onToggleExpand,
                    child: Text(
                      isExpanded ? 'Kapat' : 'Âyet Seç',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent),
                    ),
                  )
                : Icon(Icons.chevron_right_rounded, color: accent),
            onTap: () => onSelectPage(targetPage),
          ),
          if (isTafseer && isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(surah.ayetSayisi, (i) {
                  final ayahNo = i + 1;
                  final globalPage = QuranAyahPageMapper.toGlobalPage(surah.id, ayahNo);
                  return InkWell(
                    onTap: () => onSelectPage(globalPage),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 38,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: accent.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        '$ayahNo',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: textColor),
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

/// Hadis ve Risale-i Nur külliyatı için bölüm listesi ve metin içi arama sonuçları
class IslamicBookCorpusChaptersList extends ConsumerStatefulWidget {
  final String sourceKey;
  final String searchQuery;
  final ScrollController scrollController;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;

  const IslamicBookCorpusChaptersList({
    super.key,
    required this.sourceKey,
    required this.searchQuery,
    required this.scrollController,
    required this.settings,
    required this.onSelectPage,
  });

  @override
  ConsumerState<IslamicBookCorpusChaptersList> createState() =>
      _IslamicBookCorpusChaptersListState();
}

class _IslamicBookCorpusChaptersListState
    extends ConsumerState<IslamicBookCorpusChaptersList> {
  late Future<List<IslamicBookChapterData>> _chaptersFuture;
  Future<List<IslamicBookPageData>>? _searchFuture;

  @override
  void initState() {
    super.initState();
    final corpusService = ref.read(islamicBookCorpusServiceProvider);
    _chaptersFuture = corpusService.getChapters(widget.sourceKey);
    if (widget.searchQuery.length >= 2) {
      _searchFuture = corpusService.searchBook(widget.sourceKey, widget.searchQuery);
    }
  }

  @override
  void didUpdateWidget(covariant IslamicBookCorpusChaptersList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final corpusService = ref.read(islamicBookCorpusServiceProvider);
    if (oldWidget.sourceKey != widget.sourceKey) {
      _chaptersFuture = corpusService.getChapters(widget.sourceKey);
    }
    if (widget.searchQuery.length >= 2 &&
        (oldWidget.searchQuery != widget.searchQuery ||
            oldWidget.sourceKey != widget.sourceKey)) {
      _searchFuture = corpusService.searchBook(widget.sourceKey, widget.searchQuery);
    } else if (widget.searchQuery.length < 2) {
      _searchFuture = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.searchQuery.length >= 2 && _searchFuture != null) {
      return _CorpusSearchResultsList(
        future: _searchFuture!,
        scrollController: widget.scrollController,
        settings: widget.settings,
        onSelectPage: widget.onSelectPage,
      );
    }
    return _CorpusChaptersListView(
      future: _chaptersFuture,
      scrollController: widget.scrollController,
      settings: widget.settings,
      onSelectPage: widget.onSelectPage,
    );
  }
}

class _CorpusSearchResultsList extends StatelessWidget {
  final Future<List<IslamicBookPageData>> future;
  final ScrollController scrollController;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;

  const _CorpusSearchResultsList({
    required this.future,
    required this.scrollController,
    required this.settings,
    required this.onSelectPage,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<IslamicBookPageData>>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(child: CircularProgressIndicator(color: settings.accentColor));
        }
        final results = snapshot.data!;
        if (results.isEmpty) {
          return Center(
            child: Text(
              'Aranan ifadeyle eşleşen sayfa bulunamadı.',
              style: TextStyle(color: settings.textColor.withValues(alpha: 0.65)),
            ),
          );
        }
        return ListView.separated(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, idx) {
            final r = results[idx];
            return ListTile(
              tileColor: settings.cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              title: Text(
                '${r.chapterTitle} (Sayfa ${r.pageNo})',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: settings.textColor),
              ),
              subtitle: Text(
                r.turkishText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: settings.textColor.withValues(alpha: 0.7)),
              ),
              onTap: () => onSelectPage(r.pageNo),
            );
          },
        );
      },
    );
  }
}

class _CorpusChaptersListView extends StatelessWidget {
  final Future<List<IslamicBookChapterData>> future;
  final ScrollController scrollController;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;

  const _CorpusChaptersListView({
    required this.future,
    required this.scrollController,
    required this.settings,
    required this.onSelectPage,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<IslamicBookChapterData>>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(child: CircularProgressIndicator(color: settings.accentColor));
        }
        final chapters = snapshot.data!;
        return ListView.separated(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: chapters.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, idx) {
            final ch = chapters[idx];
            return ListTile(
              tileColor: settings.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: settings.accentColor.withValues(alpha: 0.20)),
              ),
              title: Text(
                ch.title,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: settings.textColor),
              ),
              subtitle: Text(
                'Başlangıç Sayfası: ${ch.startPage} • ${ch.pageCount} Sayfa/Bölüm',
                style: TextStyle(fontSize: 11.5, color: settings.textColor.withValues(alpha: 0.65)),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: settings.accentColor),
              onTap: () => onSelectPage(ch.startPage),
            );
          },
        );
      },
    );
  }
}
