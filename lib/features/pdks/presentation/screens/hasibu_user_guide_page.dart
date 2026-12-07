import 'package:flutter/material.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/guide/hasibu_user_guide_registry.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'hasibu_user_guide_detail_card.dart';
import 'hasibu_user_guide_toc_panel.dart';

/// Hasibu Kullanım Kılavuzu tam sayfasını açar.
///
/// [initialTopicId] verilirse ilgili sayfa rehberi doğrudan seçili olarak açılır;
/// aksi halde tüm kılavuz başlıkları listelenir.
Future<void> showHasibuUserGuidePage(
  BuildContext context, {
  String? initialTopicId,
}) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => HasibuUserGuidePage(initialTopicId: initialTopicId),
    ),
  );
}

/// Sayfa bazlı Hasibu Kullanım Kılavuzu tam ekran görünümü.
class HasibuUserGuidePage extends StatefulWidget {
  final String? initialTopicId;

  const HasibuUserGuidePage({
    super.key,
    this.initialTopicId,
  });

  @override
  State<HasibuUserGuidePage> createState() => _HasibuUserGuidePageState();
}

class _HasibuUserGuidePageState extends State<HasibuUserGuidePage> {
  late String _selectedId;
  late bool _showingTocOnMobile;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initial = HasibuUserGuideRegistry.resolveForTopic(
      widget.initialTopicId,
    );
    _selectedId = initial.id;
    _showingTocOnMobile =
        widget.initialTopicId == null || widget.initialTopicId!.trim().isEmpty;
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTopic(String id) {
    setState(() {
      _selectedId = id;
      _showingTocOnMobile = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final filteredSections = HasibuUserGuideRegistry.search(
      _searchController.text,
    );
    final selectedSection = HasibuUserGuideRegistry.resolveForTopic(_selectedId);

    return Scaffold(
      backgroundColor: pal.bg,
      appBar: _GuidePageAppBar(
        pal: pal,
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: isWide
                ? _WideGuideBody(
                    searchController: _searchController,
                    filteredSections: filteredSections,
                    selectedSection: selectedSection,
                    onSearchChanged: () => setState(() {}),
                    onSelectTopic: _selectTopic,
                    pal: pal,
                  )
                : _MobileGuideBody(
                    showingToc: _showingTocOnMobile,
                    searchController: _searchController,
                    filteredSections: filteredSections,
                    selectedSection: selectedSection,
                    onSearchChanged: () => setState(() {}),
                    onSelectTopic: _selectTopic,
                    onShowToc: () => setState(() => _showingTocOnMobile = true),
                  ),
          ),
        ),
      ),
      bottomNavigationBar: _GuideBottomBar(
        pal: pal,
        onClose: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _GuidePageAppBar extends StatelessWidget implements PreferredSizeWidget {
  final HasibuPalette pal;
  final VoidCallback onClose;

  const _GuidePageAppBar({
    required this.pal,
    required this.onClose,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: pal.card,
      foregroundColor: pal.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        tooltip: 'Kapat',
        onPressed: onClose,
        icon: const Icon(Icons.close_rounded),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: pal.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: pal.accent,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hasibu Kullanım Kılavuzu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                Text(
                  'Sayfa bazlı rehber & YouTube video anlatımlar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: pal.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: pal.border),
      ),
    );
  }
}

class _GuideBottomBar extends StatelessWidget {
  final HasibuPalette pal;
  final VoidCallback onClose;

  const _GuideBottomBar({
    required this.pal,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: pal.card,
        border: Border(top: BorderSide(color: pal.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FilledButton(
                key: const ValueKey('user_guide_close_button'),
                onPressed: onClose,
                child: const Text('Kapat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideGuideBody extends StatelessWidget {
  final TextEditingController searchController;
  final List<HasibuUserGuideSection> filteredSections;
  final HasibuUserGuideSection selectedSection;
  final VoidCallback onSearchChanged;
  final ValueChanged<String> onSelectTopic;
  final HasibuPalette pal;

  const _WideGuideBody({
    required this.searchController,
    required this.filteredSections,
    required this.selectedSection,
    required this.onSearchChanged,
    required this.onSelectTopic,
    required this.pal,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 300,
          child: HasibuGuideTocPanel(
            searchController: searchController,
            sections: filteredSections,
            selectedId: selectedSection.id,
            onSearchChanged: onSearchChanged,
            onSelectTopic: onSelectTopic,
          ),
        ),
        VerticalDivider(width: 1, thickness: 1, color: pal.border),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: HasibuGuideSectionDetailView(section: selectedSection),
          ),
        ),
      ],
    );
  }
}

class _MobileGuideBody extends StatelessWidget {
  final bool showingToc;
  final TextEditingController searchController;
  final List<HasibuUserGuideSection> filteredSections;
  final HasibuUserGuideSection selectedSection;
  final VoidCallback onSearchChanged;
  final ValueChanged<String> onSelectTopic;
  final VoidCallback onShowToc;

  const _MobileGuideBody({
    required this.showingToc,
    required this.searchController,
    required this.filteredSections,
    required this.selectedSection,
    required this.onSearchChanged,
    required this.onSelectTopic,
    required this.onShowToc,
  });

  @override
  Widget build(BuildContext context) {
    if (showingToc) {
      return HasibuGuideTocPanel(
        searchController: searchController,
        sections: filteredSections,
        selectedId: selectedSection.id,
        onSearchChanged: onSearchChanged,
        onSelectTopic: onSelectTopic,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('guide_mobile_all_topics_button'),
              onPressed: onShowToc,
              icon: const Icon(Icons.menu_book_outlined, size: 16),
              label: Text(
                'Tüm Sayfalar (${HasibuUserGuideRegistry.allSections.length})',
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: HasibuGuideSectionDetailView(section: selectedSection),
          ),
        ),
      ],
    );
  }
}
