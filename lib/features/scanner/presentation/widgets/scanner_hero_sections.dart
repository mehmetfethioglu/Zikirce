import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../crowdsource/presentation/crowdsource_dialog.dart';
import '../../../family_profiles/domain/family_profile_engine.dart';
import '../../../taklit_tagsis/presentation/taklit_tagsis_screen.dart';
import 'scanner_showcase_widgets.dart';

class ScannerMainContent extends StatelessWidget {
  final FamilyProfile? activeProfile;
  final TextEditingController manualBarcodeController;
  final bool isOcrProcessing;
  final Map<String, int> dbStats;
  final int selectedFilterIndex;
  final List<ShowcaseProduct> filteredProducts;
  final VoidCallback onProfileTap;
  final VoidCallback onOpenCamera;
  final VoidCallback onSubmitManualBarcode;
  final VoidCallback onOpenOcrSheet;
  final VoidCallback onOpenAllProductsModal;
  final ValueChanged<int> onFilterChanged;
  final ValueChanged<String> onOpenProductDetails;

  const ScannerMainContent({
    super.key,
    required this.activeProfile,
    required this.manualBarcodeController,
    required this.isOcrProcessing,
    required this.dbStats,
    required this.selectedFilterIndex,
    required this.filteredProducts,
    required this.onProfileTap,
    required this.onOpenCamera,
    required this.onSubmitManualBarcode,
    required this.onOpenOcrSheet,
    required this.onOpenAllProductsModal,
    required this.onFilterChanged,
    required this.onOpenProductDetails,
  });

  Color _getScoreColor(BuildContext context, int score) {
    if (score >= 80) return context.accentPrimary;
    if (score >= 60) return context.accentSecondary;
    if (score >= 40) return context.accentWarm;
    return context.accentDanger;
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;
    final String catalogLabel =
        dbStats['products']! > 0 ? 'Katalog · ${dbStats['products']}' : 'Katalog';
    final String tagsisLabel = dbStats['taklit_tagsis']! > 0
        ? 'İfşa · ${dbStats['taklit_tagsis']}'
        : 'İfşa Listesi';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Barkod Analiz',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onProfileTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.pastelSageTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_user_outlined, size: 14, color: context.accentPrimary),
                      const SizedBox(width: 5),
                      Text(
                        activeProfile?.profileName ?? 'Profil',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.pastelSageTint,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Semantics(
                  button: true,
                  label: 'Kamerayla ürün barkodu tara',
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: onOpenCamera,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.accentPrimary,
                        foregroundColor: context.onAccentPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 22),
                      label: const Text(
                        'Barkod Tara',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: manualBarcodeController,
                        style: TextStyle(color: textPrimary, fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: 'Barkod no gir...',
                          hintStyle: TextStyle(color: textSecondary, fontSize: 12.5),
                          filled: true,
                          fillColor: context.surfaceColor,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: context.accentPrimary),
                          ),
                          suffixIcon: IconButton(
                            onPressed: onSubmitManualBarcode,
                            icon: Icon(Icons.arrow_forward_rounded, color: context.accentPrimary, size: 20),
                          ),
                        ),
                        onSubmitted: (_) => onSubmitManualBarcode(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      label: 'Ürün içindekiler etiketini kamera veya galeriden oku',
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: isOcrProcessing ? null : onOpenOcrSheet,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.surfaceColor,
                            foregroundColor: textPrimary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: isOcrProcessing
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: context.accentLavender),
                                )
                              : Icon(Icons.document_scanner_outlined, size: 18, color: context.accentLavender),
                          label: const Text('OCR', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ScannerUtilityPill(
                  icon: Icons.inventory_2_outlined,
                  label: catalogLabel,
                  iconColor: context.accentPrimary,
                  iconBgColor: context.pastelSageTint,
                  onTap: onOpenAllProductsModal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ScannerUtilityPill(
                  icon: Icons.gavel_rounded,
                  label: tagsisLabel,
                  iconColor: context.accentDanger,
                  iconBgColor: context.pastelBlushTint,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TaklitTagsisScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ScannerUtilityPill(
                  icon: Icons.add_circle_outline_rounded,
                  label: 'Ürün Bildir',
                  iconColor: context.accentLavender,
                  iconBgColor: context.pastelLavenderTint,
                  onTap: () => CrowdsourceDialog.showProductContributionModal(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Öne Çıkan Ürünler',
                style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              GestureDetector(
                onTap: onOpenAllProductsModal,
                child: Text(
                  'Tümü',
                  style: TextStyle(color: context.accentPrimary, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ScannerFilterChip(label: 'Temiz 80+', selected: selectedFilterIndex == 0, onTap: () => onFilterChanged(0)),
                const SizedBox(width: 8),
                ScannerFilterChip(label: 'Doğal', selected: selectedFilterIndex == 1, onTap: () => onFilterChanged(1)),
                const SizedBox(width: 8),
                ScannerFilterChip(label: 'Tümü', selected: selectedFilterIndex == 2, onTap: () => onFilterChanged(2)),
                const SizedBox(width: 8),
                ScannerFilterChip(label: 'Riskli', selected: selectedFilterIndex == 3, onTap: () => onFilterChanged(3)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filteredProducts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BioMinimalUi.cardDecoration(context),
              child: Text('Bu filtrede ürün bulunamadı.', style: TextStyle(color: textSecondary, fontSize: 13)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredProducts.take(12).length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = filteredProducts[index];
                return ShowcaseProductTile(
                  item: item,
                  scoreColor: _getScoreColor(context, item.score),
                  onTap: () => onOpenProductDetails(item.barcode),
                );
              },
            ),
        ],
      ),
    );
  }
}
