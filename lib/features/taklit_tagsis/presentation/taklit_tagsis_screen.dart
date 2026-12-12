import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/taklit_tagsis_service.dart';
import 'widgets/taklit_tagsis_brand_card.dart';
import 'widgets/taklit_tagsis_detail_sheet.dart';
import 'widgets/taklit_tagsis_filter_bar.dart';

export 'widgets/taklit_tagsis_brand_card.dart';

class TaklitTagsisScreen extends StatefulWidget {
  const TaklitTagsisScreen({super.key});

  @override
  State<TaklitTagsisScreen> createState() => _TaklitTagsisScreenState();
}

class _TaklitTagsisScreenState extends State<TaklitTagsisScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<TaklitTagsisBrandGroup> _brandGroups = [];
  List<TaklitTagsisBrandGroup> _filteredGroups = [];
  int _totalRawRecords = 0;
  DateTime? _lastSyncDate;
  bool _isLoading = true;
  bool _isSyncing = false;

  String _selectedCategory = 'Tümü';
  String _selectedRiskFilter = 'ALL'; // 'ALL', 'HAZARD', 'FRAUD'

  static const List<String> _categories = [
    'Tümü',
    'Süt ve Süt Ürünleri',
    'Et ve Et Ürünleri',
    'Bitkisel Yağlar',
    'Baharatlar',
    'Alkolsüz İçecekler',
    'Bal ve Arı Ürünleri',
    'Çikolata ve Şekerleme',
    'Bitki, Çay ve Kahve',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final rawItems = await TaklitTagsisService.getAllItems();
    final groups = TaklitTagsisService.groupItemsByBrand(rawItems);
    final lastSync = await TaklitTagsisService.getLastSyncDate();

    if (!mounted) return;
    setState(() {
      _totalRawRecords = rawItems.length;
      _brandGroups = groups;
      _lastSyncDate = lastSync;
      _applyFilter();
      _isLoading = false;
    });
  }

  void _applyFilter() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _filteredGroups = _brandGroups.where((group) {
        if (_selectedRiskFilter == 'HAZARD' && !group.hasHealthHazard) return false;
        if (_selectedRiskFilter == 'FRAUD' && group.hasHealthHazard) return false;

        if (_selectedCategory != 'Tümü') {
          final catQuery = _selectedCategory.toLowerCase();
          final matchesGroupCat = group.primaryCategory.toLowerCase().contains(catQuery);
          final matchesProductCat = group.products.any((p) => p.category.toLowerCase().contains(catQuery));
          if (!matchesGroupCat && !matchesProductCat) return false;
        }

        if (query.isNotEmpty) {
          final matchesBrand = group.brandName.toLowerCase().contains(query);
          final matchesCompany = group.companyName.toLowerCase().contains(query);
          final matchesReasons = group.uniqueReasons.any((r) => r.toLowerCase().contains(query));
          final matchesProduct = group.products.any(
            (p) => p.productName.toLowerCase().contains(query) || p.reason.toLowerCase().contains(query),
          );
          if (!matchesBrand && !matchesCompany && !matchesReasons && !matchesProduct) return false;
        }
        return true;
      }).toList();
    });
  }

  Future<void> _syncLatest() async {
    setState(() => _isSyncing = true);
    final addedCount = await TaklitTagsisService.syncLatestList();
    await _loadData();
    if (!mounted) return;
    setState(() => _isSyncing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          addedCount > 0
              ? 'Buluttan $addedCount yeni bakanlık kaydı eklendi.'
              : 'Bakanlık taklit/tağşiş veritabanı en güncel durumda.',
        ),
        backgroundColor: AppColors.primaryEmerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _resetFilters() {
    _searchController.clear();
    _selectedCategory = 'Tümü';
    _selectedRiskFilter = 'ALL';
    _applyFilter();
  }

  @override
  Widget build(BuildContext context) {
    final hazardCount = _brandGroups.where((g) => g.hasHealthHazard).length;
    final fraudCount = _brandGroups.length - hazardCount;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bakanlık Kara Listesi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            if (!_isLoading)
              Text(
                '${_filteredGroups.length} Marka / Firma Listeleniyor',
                style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5, fontWeight: FontWeight.normal),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: _isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryMint),
                  )
                : const Icon(Icons.sync_rounded, color: AppColors.primaryMint),
            tooltip: 'Bakanlıktan Güncelle',
            onPressed: _isSyncing ? null : _syncLatest,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _syncLatest,
        color: AppColors.dangerRed,
        child: Column(
          children: [
            TaklitTagsisTrustBanner(totalRawRecords: _totalRawRecords, lastSyncDate: _lastSyncDate),
            TaklitTagsisFilterBar(
              searchController: _searchController,
              onSearchChanged: (_) => _applyFilter(),
              onClearSearch: () {
                _searchController.clear();
                _applyFilter();
              },
              selectedRiskFilter: _selectedRiskFilter,
              onRiskFilterChanged: (value) {
                _selectedRiskFilter = value;
                _applyFilter();
              },
              totalCount: _brandGroups.length,
              hazardCount: hazardCount,
              fraudCount: fraudCount,
              categories: _categories,
              selectedCategory: _selectedCategory,
              onCategorySelected: (cat) {
                _selectedCategory = cat;
                _applyFilter();
              },
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primaryEmerald))
                  : _filteredGroups.isEmpty
                      ? TaklitTagsisEmptyState(onResetFilters: _resetFilters)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                          itemCount: _filteredGroups.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final group = _filteredGroups[index];
                            return TaklitTagsisBrandCard(
                              group: group,
                              onTap: () => TaklitTagsisDetailSheet.show(context, group),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
