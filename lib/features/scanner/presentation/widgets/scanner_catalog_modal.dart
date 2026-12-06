import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../network/domain/offline_fallback_manager.dart';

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
  List<Map<String, dynamic>> _allProducts = [];
  List<Map<String, dynamic>> _filteredProducts = [];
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
    try {
      final Database db = await DatabaseHelper().database;
      final boycottRows = await db.query('boycott_brands');
      final results = await db.query(
        'offline_ai_snapshots',
        columns: ['barcode', 'product_name', 'brand', 'ai_summary_json'],
        limit: 300,
      );

      final List<Map<String, dynamic>> list = [];
      for (final row in results) {
        final summary = jsonDecode(row['ai_summary_json'] as String);
        final String name = row['product_name'] as String? ?? 'Ürün';
        final String brand = row['brand'] as String? ?? '';
        final boycott = OfflineFallbackManager.evaluateBoycottStatus(
          productName: name,
          brandName: brand,
          boycottBrands: boycottRows,
        );
        final String boycottStatus = boycott['status_flag'] ?? 'CLEAR';
        if (boycottStatus == 'FLAGGED' || boycottStatus == 'CAUTION') {
          continue;
        }
        list.add({
          'barcode': row['barcode'],
          'product_name': name,
          'brand': brand,
          'organic_score': summary['organic_score'] ?? 50,
          'verdict': summary['verdict'] ?? 'Analiz Edilmiş Ürün',
        });
      }

      list.sort(
        (a, b) =>
            (b['organic_score'] as int).compareTo(a['organic_score'] as int),
      );

      if (mounted) {
        setState(() {
          _allProducts = list;
          _filteredProducts = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('ScannerAllProductsCatalogModal._loadProducts error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filter(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredProducts = _allProducts;
      } else {
        _filteredProducts = _allProducts.where((p) {
          final name = (p['product_name'] as String).toLowerCase();
          final brand = (p['brand'] as String).toLowerCase();
          final barcode = (p['barcode'] as String).toLowerCase();
          return name.contains(q) || brand.contains(q) || barcode.contains(q);
        }).toList();
      }
    });
  }

  Color _getScoreColor(BuildContext context, int score) {
    if (score >= 80) return context.accentPrimary;
    if (score >= 60) return context.accentSecondary;
    if (score >= 40) return context.accentWarm;
    return context.accentDanger;
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: surfaceColor,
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Ürün Kataloğu (${_allProducts.length})',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: TextField(
              controller: _searchController,
              onChanged: _filter,
              style: TextStyle(color: textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ürün adı, marka veya barkod ara...',
                hintStyle: TextStyle(
                  color: textSecondary.withValues(alpha: 0.75),
                  fontSize: 13,
                ),
                prefixIcon: Icon(Icons.search, color: context.accentPrimary),
                isDense: true,
                filled: true,
                fillColor: context.subtleSurfaceColor,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 11,
                  horizontal: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      color: context.accentPrimary,
                    ),
                  )
                : _filteredProducts.isEmpty
                    ? Center(
                        child: Text(
                          'Eşleşen ürün bulunamadı.',
                          style: TextStyle(color: textSecondary),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemCount: _filteredProducts.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _filteredProducts[index];
                          final int score = item['organic_score'] as int;
                          final scoreColor = _getScoreColor(context, score);
                          return ListTile(
                            onTap: () => widget.onProductSelected(
                              item['barcode'] as String,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: scoreColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  '$score',
                                  style: TextStyle(
                                    color: scoreColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              item['product_name'] as String,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${item['brand']} · ${item['verdict']}',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 11.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: textSecondary,
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
