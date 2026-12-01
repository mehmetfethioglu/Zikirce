import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../../kuran/presentation/widgets/mushaf_page_widget.dart';
import '../../../kuran/providers/kuran_providers.dart';

/// Mukabele ekranının klasik Mushaf sayfa görünümü (`PageView`).
class MukabeleMushafPageView extends ConsumerWidget {
  final PageController pageController;
  final int currentPage;
  final List<QuranAyatModel> pageVerses;
  final ValueChanged<int> onPageChanged;
  final void Function(int verseIndex, int wordOrder) onWordTapped;
  final ValueChanged<int> onAyahTapped;

  const MukabeleMushafPageView({
    super.key,
    required this.pageController,
    required this.currentPage,
    required this.pageVerses,
    required this.onPageChanged,
    required this.onWordTapped,
    required this.onAyahTapped,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PageView.builder(
      controller: pageController,
      reverse: true,
      itemCount: 605,
      onPageChanged: (index) {
        final newPage = index + 1;
        if (newPage != currentPage) {
          onPageChanged(newPage);
        }
      },
      itemBuilder: (context, index) {
        final pageNum = index + 1;
        final pageAsync = ref.watch(quranPageDataProvider(pageNum));
        return pageAsync.when(
          data: (data) => MushafPageWidget(
            pageData: data,
            isActivePage: pageNum == currentPage,
            viewportTopOverlayInset: 0.0,
            viewportBottomOverlayInset: 0.0,
            onWordTap: (surahId, ayahId, wordOrder) {
              final vIdx = pageVerses.indexWhere(
                (v) => v.sureId == surahId && v.ayetId == ayahId,
              );
              if (vIdx != -1) {
                onWordTapped(vIdx, wordOrder);
              }
            },
            onAyahTapOverride: (surahId, ayahId) {
              final vIdx = pageVerses.indexWhere(
                (v) => v.sureId == surahId && v.ayetId == ayahId,
              );
              if (vIdx != -1) {
                onAyahTapped(vIdx);
              }
            },
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Sayfa yüklenemedi: $e')),
        );
      },
    );
  }
}
