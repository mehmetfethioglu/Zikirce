import 'package:flutter/material.dart';

import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/theme/app_colors.dart';

/// Mukabele için 30 Cüz ve 605 Sayfa hızlı atlama alt çekmecesi.
void showMukabeleJuzPageSelectorSheet({
  required BuildContext context,
  required int currentPage,
  required ValueChanged<int> onSelectPage,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _MukabeleJuzPageSheetBody(
      currentPage: currentPage,
      onSelectPage: (page) {
        Navigator.of(ctx).pop();
        onSelectPage(page);
      },
      onClose: () => Navigator.of(ctx).pop(),
    ),
  );
}

class _MukabeleJuzPageSheetBody extends StatelessWidget {
  final int currentPage;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onClose;

  const _MukabeleJuzPageSheetBody({
    required this.currentPage,
    required this.onSelectPage,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1B1E24) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E2B27);
    final gold = isDark ? AppColors.gold400 : const Color(0xFFB57D15);

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cüz / Sayfa Seçimi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClose,
                ),
              ],
            ),
          ),
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TabBar(
                    indicatorColor: gold,
                    labelColor: gold,
                    unselectedLabelColor:
                        isDark ? Colors.white60 : Colors.black54,
                    tabs: const [
                      Tab(text: '30 Cüz'),
                      Tab(text: 'Sayfalar'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _MukabeleJuzGrid(
                          currentPage: currentPage,
                          isDark: isDark,
                          gold: gold,
                          textColor: textColor,
                          onSelectPage: onSelectPage,
                        ),
                        _MukabelePageNumberList(
                          currentPage: currentPage,
                          gold: gold,
                          textColor: textColor,
                          onSelectPage: onSelectPage,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MukabeleJuzGrid extends StatelessWidget {
  final int currentPage;
  final bool isDark;
  final Color gold;
  final Color textColor;
  final ValueChanged<int> onSelectPage;

  const _MukabeleJuzGrid({
    required this.currentPage,
    required this.isDark,
    required this.gold,
    required this.textColor,
    required this.onSelectPage,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.0,
      ),
      itemCount: 30,
      itemBuilder: (context, idx) {
        final juz = idx + 1;
        final startPage = SurahDataProvider.getJuzStartPage(juz);
        final isCurrent =
            currentPage >= startPage && currentPage < startPage + 20;

        return InkWell(
          onTap: () => onSelectPage(startPage),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              color: isCurrent
                  ? gold.withValues(alpha: 0.25)
                  : (isDark
                      ? const Color(0xFF23262F)
                      : const Color(0xFFF4EFE6)),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isCurrent ? gold : Colors.transparent,
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$juz',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isCurrent ? gold : textColor,
                  ),
                ),
                Text(
                  'Cüz',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MukabelePageNumberList extends StatelessWidget {
  final int currentPage;
  final Color gold;
  final Color textColor;
  final ValueChanged<int> onSelectPage;

  const _MukabelePageNumberList({
    required this.currentPage,
    required this.gold,
    required this.textColor,
    required this.onSelectPage,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 605,
      itemBuilder: (context, idx) {
        final page = idx + 1;
        final isCurrent = page == currentPage;
        return ListTile(
          selected: isCurrent,
          selectedTileColor: gold.withValues(alpha: 0.12),
          title: Text(
            'Sayfa $page',
            style: TextStyle(
              color: textColor,
              fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          onTap: () => onSelectPage(page),
        );
      },
    );
  }
}
