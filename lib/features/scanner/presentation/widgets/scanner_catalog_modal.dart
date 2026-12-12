import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/scanner_catalog_repository.dart';

class ScannerAllProductsCatalogModal extends StatefulWidget {
  final ValueChanged<String> onProductSelected;

  const ScannerAllProductsCatalogModal({
    super.key,
    required this.onProductSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onSelectBarcode,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => ScannerAllProductsCatalogModal(
        onProductSelected: (barcode) {
          Navigator.pop(modalCtx);
          onSelectBarcode(barcode);
        },
      ),
    );
  }

  @override
  State<ScannerAllProductsCatalogModal> createState() =>
      _ScannerAllProductsCatalogModalState();
}

class _ScannerAllProductsCatalogModalState
    extends State<ScannerAllProductsCatalogModal> {
  final TextEditingController _searchController = TextEditingController();
  List<CatalogProductSummary> _allProducts = [];
  List<CatalogProductSummary> _filteredProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final list = await ScannerCatalogRepository.loadCatalogProducts();
    if (!mounted) return;
    setState(() {
      _allProducts = list;
      _filteredProducts = list;
      _isLoading = false;
    });
  }

  void _filter(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredProducts = _allProducts;
      } else {
        _filteredProducts = _allProducts.where((p) {
          return p.productName.toLowerCase().contains(q) ||
              p.brand.toLowerCase().contains(q) ||
              p.barcode.toLowerCase().contains(q);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: textSecondary.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          _CatalogModalHeader(
            totalCount: _allProducts.length,
            onClose: () => Navigator.pop(context),
          ),
          _CatalogSearchBox(
            controller: _searchController,
            onChanged: _filter,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          const Divider(height: 1),
          Expanded(
            child: _CatalogProductsList(
              isLoading: _isLoading,
              items: _filteredProducts,
              onSelectBarcode: widget.onProductSelected,
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogModalHeader extends StatelessWidget {
  final int totalCount;
  final VoidCallback onClose;

  const _CatalogModalHeader({required this.totalCount, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Ürün Kataloğu ($totalCount)',
              style: TextStyle(color: context.textPrimaryColor, fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(icon: Icon(Icons.close, color: context.textSecondaryColor), onPressed: onClose),
        ],
      ),
    );
  }
}

class _CatalogSearchBox extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final Color textPrimary;
  final Color textSecondary;

  const _CatalogSearchBox({
    required this.controller,
    required this.onChanged,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(color: textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Ürün adı, marka veya barkod ara...',
          hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.75), fontSize: 13),
          prefixIcon: Icon(Icons.search, color: context.accentPrimary),
          isDense: true,
          filled: true,
          fillColor: context.subtleSurfaceColor,
          contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}

class _CatalogProductsList extends StatelessWidget {
  final bool isLoading;
  final List<CatalogProductSummary> items;
  final ValueChanged<String> onSelectBarcode;

  const _CatalogProductsList({
    required this.isLoading,
    required this.items,
    required this.onSelectBarcode,
  });

  Color _scoreColor(BuildContext context, int score) {
    if (score >= 80) return context.accentPrimary;
    if (score >= 60) return context.accentSecondary;
    if (score >= 40) return context.accentWarm;
    return context.accentDanger;
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: context.accentPrimary));
    }
    if (items.isEmpty) {
      return Center(child: Text('Eşleşen ürün bulunamadı.', style: TextStyle(color: textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = items[index];
        final scoreColor = _scoreColor(context, item.organicScore);
        return ListTile(
          onTap: () => onSelectBarcode(item.barcode),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: scoreColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
            child: Center(
              child: Text(
                '${item.organicScore}',
                style: TextStyle(color: scoreColor, fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ),
          ),
          title: Text(
            item.productName,
            style: TextStyle(color: context.textPrimaryColor, fontSize: 13.5, fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${item.brand} · ${item.verdict}',
            style: TextStyle(color: textSecondary, fontSize: 11.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(Icons.chevron_right_rounded, size: 18, color: textSecondary),
        );
      },
    );
  }
}
