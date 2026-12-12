import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/crowdsource_repository.dart';
import 'crowdsource_barcode_camera_sheet.dart';
import 'crowdsource_ocr_helpers.dart';
import 'crowdsource_reward_modal.dart';

/// Modal bottom sheet guiding community members through adding a new product with 3 verification captures.
class CrowdsourceContributionSheet extends StatefulWidget {
  final String? initialBarcode;
  final String? prefilledProductName;
  final String? prefilledBrand;

  const CrowdsourceContributionSheet({
    super.key,
    this.initialBarcode,
    this.prefilledProductName,
    this.prefilledBrand,
  });

  @override
  State<CrowdsourceContributionSheet> createState() => _CrowdsourceContributionSheetState();
}

class _CrowdsourceContributionSheetState extends State<CrowdsourceContributionSheet> {
  late final TextEditingController _barcodeController;
  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _ingredientsController;
  late bool _hasBarcodePhoto;
  late bool _hasPackagingPhoto;
  bool _hasIngredientsPhoto = false;

  @override
  void initState() {
    super.initState();
    _barcodeController = TextEditingController(text: widget.initialBarcode ?? '');
    _nameController = TextEditingController(text: widget.prefilledProductName ?? '');
    _brandController = TextEditingController(text: widget.prefilledBrand ?? '');
    _ingredientsController = TextEditingController();
    _hasBarcodePhoto = widget.initialBarcode != null && widget.initialBarcode!.isNotEmpty;
    _hasPackagingPhoto = widget.prefilledProductName != null && widget.prefilledProductName!.isNotEmpty;

    if (_hasBarcodePhoto) {
      _prefillExistingProduct(widget.initialBarcode!);
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _brandController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  Future<void> _prefillExistingProduct(String barcode) async {
    final data = await CrowdsourceRepository.lookupBarcodeAndCheckExistence(barcode);
    if (!mounted || data == null || data['exists'] != true) return;
    if (_nameController.text.isEmpty) _nameController.text = data['product_name'] ?? '';
    if (_brandController.text.isEmpty) _brandController.text = data['brand'] ?? '';
    if (_ingredientsController.text.isEmpty) _ingredientsController.text = data['ingredients'] ?? '';
    setState(() {});
  }

  Future<void> _submit() async {
    final barcode = _barcodeController.text.trim();
    final name = _nameController.text.trim();
    final brand = _brandController.text.trim();
    final ingText = _ingredientsController.text.trim();

    if (!_hasBarcodePhoto || !_hasPackagingPhoto || !_hasIngredientsPhoto) {
      final missing = [
        if (!_hasBarcodePhoto) 'Barkod Taraması',
        if (!_hasPackagingPhoto) 'Ambalaj Fotoğrafı',
        if (!_hasIngredientsPhoto) 'İçindekiler Fotoğrafı',
      ];
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Temiz veri ilkesi gereği tüm taramalar zorunludur! Eksik: ${missing.join(", ")}'),
          backgroundColor: AppColors.dangerRed,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }
    if (!RegExp(r'^\d{8,14}$').hasMatch(barcode)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Standart dışı barkod! Barkod no 8-14 hane arasında sadece rakamlardan oluşmalıdır (Örn: EAN-13).'),
          backgroundColor: AppColors.dangerRed,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }
    if (name.isEmpty || brand.isEmpty || ingText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Lütfen Ürün Adı, Marka ve İçindekiler alanlarını eksiksiz kontrol edip doldurunuz.'),
          backgroundColor: AppColors.dangerRed,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    try {
      final reward = await CrowdsourceRepository.submitProductContribution(
        barcode: barcode,
        name: name,
        brand: brand,
        ingText: ingText,
        hasBarcodePhoto: _hasBarcodePhoto,
        hasPackagingPhoto: _hasPackagingPhoto,
        hasIngredientsPhoto: _hasIngredientsPhoto,
      );
      if (!mounted) return;
      Navigator.pop(context);
      showCrowdsourceRewardModal(context, reward);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Katkı Kaydedildi: $name ($barcode)'), backgroundColor: AppColors.primaryEmerald),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;

    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.88,
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: context.cardBorderColor),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.add_a_photo, color: AppColors.primaryMint, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Topluluk Veri Katkısı & Ürün Ekle',
                      style: TextStyle(color: context.textPrimaryColor, fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(icon: Icon(Icons.close, color: textSecondary), onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: _ContributionFormBody(
                barcodeController: _barcodeController,
                nameController: _nameController,
                brandController: _brandController,
                ingredientsController: _ingredientsController,
                hasBarcodePhoto: _hasBarcodePhoto,
                hasPackagingPhoto: _hasPackagingPhoto,
                hasIngredientsPhoto: _hasIngredientsPhoto,
                onBarcodeChanged: (val) {
                  if (val.length >= 8) _prefillExistingProduct(val);
                },
                onScanBarcode: () => openCrowdsourceBarcodeCamera(
                  context,
                  barcodeController: _barcodeController,
                  nameController: _nameController,
                  brandController: _brandController,
                  ingredientsController: _ingredientsController,
                  onSuccess: () => setState(() => _hasBarcodePhoto = true),
                ),
                onScanPackaging: () => captureCrowdsourcePhotoAndPerformOcr(
                  context,
                  mode: 'PACKAGING',
                  nameController: _nameController,
                  brandController: _brandController,
                  ingredientsController: _ingredientsController,
                  onSuccess: () => setState(() => _hasPackagingPhoto = true),
                ),
                onScanIngredients: () => captureCrowdsourcePhotoAndPerformOcr(
                  context,
                  mode: 'INGREDIENTS',
                  nameController: _nameController,
                  brandController: _brandController,
                  ingredientsController: _ingredientsController,
                  onSuccess: () => setState(() => _hasIngredientsPhoto = true),
                ),
                onSubmit: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContributionFormBody extends StatelessWidget {
  final TextEditingController barcodeController;
  final TextEditingController nameController;
  final TextEditingController brandController;
  final TextEditingController ingredientsController;
  final bool hasBarcodePhoto;
  final bool hasPackagingPhoto;
  final bool hasIngredientsPhoto;
  final ValueChanged<String> onBarcodeChanged;
  final VoidCallback onScanBarcode;
  final VoidCallback onScanPackaging;
  final VoidCallback onScanIngredients;
  final VoidCallback onSubmit;

  const _ContributionFormBody({
    required this.barcodeController,
    required this.nameController,
    required this.brandController,
    required this.ingredientsController,
    required this.hasBarcodePhoto,
    required this.hasPackagingPhoto,
    required this.hasIngredientsPhoto,
    required this.onBarcodeChanged,
    required this.onScanBarcode,
    required this.onScanPackaging,
    required this.onScanIngredients,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🛡️ Veri Temizliği İlkesi: Ürününüzün sisteme kaydolması için Barkod, Ambalaj Önü ve İçindekiler etiketinin 3\'ünün de kamerayla çekilmesi zorunludur.',
            style: TextStyle(color: textSecondary, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 16),
          Text('1. Ürün Fotoğrafları & Taramalar (Zorunlu 3 Adım)', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: CrowdsourcePhotoTile(title: 'Barkod Çek', icon: Icons.qr_code_scanner, isCaptured: hasBarcodePhoto, onTap: onScanBarcode)),
              const SizedBox(width: 8),
              Expanded(child: CrowdsourcePhotoTile(title: 'Ambalaj Önü Çek', icon: Icons.shopping_bag_outlined, isCaptured: hasPackagingPhoto, onTap: onScanPackaging)),
              const SizedBox(width: 8),
              Expanded(child: CrowdsourcePhotoTile(title: 'İçindekiler Çek', icon: Icons.receipt_long_outlined, isCaptured: hasIngredientsPhoto, onTap: onScanIngredients)),
            ],
          ),
          const SizedBox(height: 20),
          Text('2. Ürün Detayları (Fotoğraftan / OCR Otomatik Doldurulur)', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(
            controller: barcodeController,
            keyboardType: TextInputType.number,
            style: TextStyle(color: textPrimary, fontSize: 14),
            onChanged: onBarcodeChanged,
            decoration: InputDecoration(
              labelText: 'Barkod Numarası',
              prefixIcon: const Icon(Icons.barcode_reader, color: AppColors.primaryEmerald),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: nameController,
            style: TextStyle(color: textPrimary, fontSize: 14),
            decoration: InputDecoration(
              labelText: 'Ürün Adı',
              prefixIcon: const Icon(Icons.fastfood_outlined, color: AppColors.primaryEmerald),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: brandController,
            style: TextStyle(color: textPrimary, fontSize: 14),
            decoration: InputDecoration(
              labelText: 'Marka / Üretici Firma',
              prefixIcon: const Icon(Icons.storefront_outlined, color: AppColors.primaryEmerald),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ingredientsController,
            maxLines: 4,
            style: TextStyle(color: textPrimary, fontSize: 13),
            decoration: InputDecoration(
              labelText: 'İçindekiler Metni',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryEmerald,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 4,
              ),
              icon: const Icon(Icons.cloud_upload_outlined, size: 22),
              label: const Text('Katkıyı Kaydet & Gönder', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              onPressed: onSubmit,
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
