import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/crowdsource_repository.dart';

/// Opens live camera barcode scanner modal and pre-fills matching database details if found.
void openCrowdsourceBarcodeCamera(
  BuildContext context, {
  required TextEditingController barcodeController,
  required TextEditingController nameController,
  required TextEditingController brandController,
  required TextEditingController ingredientsController,
  required VoidCallback onSuccess,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BarcodeScannerCameraSheet(
      onBarcodeScanned: (code) async {
        barcodeController.text = code;
        final existingData = await CrowdsourceRepository.lookupBarcodeAndCheckExistence(code);
        if (!ctx.mounted) return;
        Navigator.pop(ctx);
        onSuccess();
        if (existingData != null && existingData['exists'] == true) {
          _applyExistingBarcodeData(
            ctx,
            code: code,
            existingData: existingData,
            nameController: nameController,
            brandController: brandController,
            ingredientsController: ingredientsController,
          );
          return;
        }
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('✅ Yeni ürün barkodu okundu: $code (Veritabanında bulunamadı, yeni ürün ekleyebilirsiniz).'),
            backgroundColor: AppColors.primaryEmerald,
            duration: const Duration(seconds: 3),
          ),
        );
      },
    ),
  );
}

void _applyExistingBarcodeData(
  BuildContext context, {
  required String code,
  required Map<String, dynamic> existingData,
  required TextEditingController nameController,
  required TextEditingController brandController,
  required TextEditingController ingredientsController,
}) {
  final name = existingData['product_name'] as String? ?? '';
  final brand = existingData['brand'] as String? ?? '';
  final ingredients = existingData['ingredients'] as String? ?? '';
  if (name.isNotEmpty) nameController.text = name;
  if (brand.isNotEmpty) brandController.text = brand;
  if (ingredients.isNotEmpty) ingredientsController.text = ingredients;

  showDialog<void>(
    context: context,
    builder: (dlgCtx) => AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.cautionGold, size: 24),
          SizedBox(width: 8),
          Expanded(child: Text('Ürün Zaten Kayıtlı!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Barkod: $code', style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Text('Mevcut Ürün: $name\nMarka: $brand', style: TextStyle(color: context.textPrimaryColor, fontSize: 13)),
          const SizedBox(height: 12),
          Text(
            '⚠️ Bu ürün veritabanımızda zaten mevcuttur. Eğer eksik bilgi tamamlayacaksanız formu düzenleyebilirsiniz.',
            style: TextStyle(color: context.textSecondaryColor, fontSize: 12, height: 1.4),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dlgCtx),
          child: const Text('Tamam, Formu Düzenle', style: TextStyle(color: AppColors.primaryEmerald, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

class _BarcodeScannerCameraSheet extends StatefulWidget {
  final Future<void> Function(String code) onBarcodeScanned;

  const _BarcodeScannerCameraSheet({required this.onBarcodeScanned});

  @override
  State<_BarcodeScannerCameraSheet> createState() => _BarcodeScannerCameraSheetState();
}

class _BarcodeScannerCameraSheetState extends State<_BarcodeScannerCameraSheet> {
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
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
            decoration: BoxDecoration(color: textSecondary.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.qr_code_scanner, color: AppColors.primaryEmerald, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Canlı Kamera Barkod Tarayıcı', style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                IconButton(icon: Icon(Icons.close, color: textSecondary), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  onDetect: (capture) async {
                    if (_processing) return;
                    final code = capture.barcodes.isNotEmpty ? capture.barcodes.first.rawValue : null;
                    if (code == null) return;
                    _processing = true;
                    await widget.onBarcodeScanned(code);
                  },
                ),
                Center(
                  child: Container(
                    width: 280,
                    height: 180,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.primaryEmerald, width: 3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(child: Icon(Icons.qr_code_scanner, color: AppColors.primaryMint, size: 48)),
                  ),
                ),
                Positioned(
                  top: 20,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.5)),
                    ),
                    child: const Text(
                      'Ürün barkodunu çerçevenin ortasına getirin',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
