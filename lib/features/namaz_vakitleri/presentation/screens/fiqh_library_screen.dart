import 'package:flutter/material.dart';
import '../../../../app/router/safe_navigation.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../data/farz_32_data.dart';
import '../../data/fiqh_library_repository.dart';
import '../../domain/models/farz_knowledge_item.dart';
import '../widgets/farz_detail_modal_sheet.dart';
import '../widgets/farz_knowledge_card.dart';
import '../widgets/fiqh_library_controls.dart';

class FiqhLibraryScreen extends StatelessWidget {
  final int? initialFarzId;
  final void Function(int farzId)? onStartQuizForFarz;

  const FiqhLibraryScreen({
    super.key,
    this.initialFarzId,
    this.onStartQuizForFarz,
  });

  /// Opens the 32 Farz detail modal bottom sheet directly on top of the active screen.
  static Future<bool> showFarzDetailSheet(
    BuildContext context, {
    required int farzId,
    String? prayerName,
  }) async {
    final target = kFarz32List.cast<FarzKnowledgeItem?>().firstWhere(
          (item) => item?.id == farzId,
          orElse: () => null,
        );
    if (target == null) return false;

    final readIds = await FiqhLibraryRepository.loadCompletedFarzIds();
    if (!context.mounted) return false;

    HapticService.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FarzDetailModalSheet(
        item: target,
        prayerName: prayerName,
        isRead: readIds.contains(target.id),
        onToggleRead: () async {
          HapticService.selectionClick();
          if (readIds.contains(target.id)) {
            readIds.remove(target.id);
          } else {
            readIds.add(target.id);
          }
          await FiqhLibraryRepository.saveCompletedFarzIds(readIds);
        },
      ),
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return FiqhLibraryView(
      isEmbedded: false,
      initialFarzId: initialFarzId,
      onStartQuizForFarz: onStartQuizForFarz,
    );
  }
}

class FiqhLibraryView extends StatefulWidget {
  final bool isEmbedded;
  final int? initialFarzId;
  final void Function(int farzId)? onStartQuizForFarz;

  const FiqhLibraryView({
    super.key,
    this.isEmbedded = false,
    this.initialFarzId,
    this.onStartQuizForFarz,
  });

  @override
  State<FiqhLibraryView> createState() => _FiqhLibraryViewState();
}

class _FiqhLibraryViewState extends State<FiqhLibraryView> {
  String _selectedCategoryName = 'Tümü';
  String _searchQuery = '';
  final Set<int> _readFarzIds = {};
  bool _isLoadingProgress = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadReadStatus();
    if (widget.initialFarzId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = kFarz32List.cast<FarzKnowledgeItem?>().firstWhere(
              (item) => item?.id == widget.initialFarzId,
              orElse: () => null,
            );
        if (target != null && mounted) _openFarzDetailSheet(target);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadReadStatus() async {
    final ids = await FiqhLibraryRepository.loadCompletedFarzIds();
    if (!mounted) return;
    setState(() {
      _readFarzIds
        ..clear()
        ..addAll(ids);
      _isLoadingProgress = false;
    });
  }

  Future<void> _toggleReadStatus(int farzId) async {
    HapticService.selectionClick();
    setState(() {
      if (_readFarzIds.contains(farzId)) {
        _readFarzIds.remove(farzId);
      } else {
        _readFarzIds.add(farzId);
      }
    });
    await FiqhLibraryRepository.saveCompletedFarzIds(_readFarzIds);
  }

  List<FarzKnowledgeItem> get _filteredList {
    return kFarz32List.where((item) {
      final matchesCategory = _selectedCategoryName == 'Tümü' ||
          item.category.shortName == _selectedCategoryName ||
          item.category.displayName == _selectedCategoryName;
      final query = _searchQuery.toLowerCase();
      final matchesSearch = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.term.toLowerCase().contains(query) ||
          item.notificationSummary.toLowerCase().contains(query) ||
          item.fullContent.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _openFarzDetailSheet(FarzKnowledgeItem item) {
    HapticService.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FarzDetailModalSheet(
        item: item,
        isRead: _readFarzIds.contains(item.id),
        onToggleRead: () => _toggleReadStatus(item.id),
        onStartQuiz: widget.onStartQuizForFarz != null
            ? () => widget.onStartQuizForFarz!(item.id)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final items = _filteredList;
    final completedCount = _readFarzIds.length;
    final totalCount = kFarz32List.length;
    final progressRatio = totalCount > 0 ? (completedCount / totalCount) : 0.0;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.isEmbedded) ...[
          Text(
            '32 Farz İlmihal Rehberi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),
        ],
        FiqhProgressBanner(
          colors: colors,
          completedCount: completedCount,
          totalCount: totalCount,
          progressRatio: progressRatio,
          isLoadingProgress: _isLoadingProgress,
        ),
        const SizedBox(height: 14),
        FiqhSearchBar(
          colors: colors,
          controller: _searchController,
          searchQuery: _searchQuery,
          onChanged: (val) => setState(() => _searchQuery = val.trim()),
          onClear: () {
            _searchController.clear();
            setState(() => _searchQuery = '');
          },
        ),
        const SizedBox(height: 12),
        FiqhCategoryFilterRow(
          colors: colors,
          selectedCategoryName: _selectedCategoryName,
          onSelectCategory: (cat) => setState(() => _selectedCategoryName = cat),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          FiqhEmptySearchState(colors: colors)
        else
          ...items.map(
            (item) => FarzKnowledgeCard(
              colors: colors,
              item: item,
              isRead: _readFarzIds.contains(item.id),
              onOpenDetail: () => _openFarzDetailSheet(item),
              onToggleRead: () => _toggleReadStatus(item.id),
              onStartQuiz: widget.onStartQuizForFarz != null
                  ? () => widget.onStartQuizForFarz!(item.id)
                  : null,
            ),
          ),
      ],
    );

    if (widget.isEmbedded) return content;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        backgroundColor: colors.headerBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: colors.primaryText,
            size: 20,
          ),
          onPressed: () => safePopOrGo(context, fallbackLocation: '/namaz'),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '32 Farz İlmihal Rehberi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
            Text(
              'Diyanet İşleri Başkanlığı İlmihali Kaynaklı',
              style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt),
            ),
          ],
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [content],
      ),
    );
  }
}
