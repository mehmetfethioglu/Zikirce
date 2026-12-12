import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/crowdsource_repository.dart';
import 'widgets/crowdsource_contribution_sheet.dart';

class CrowdsourceDialog {
  /// Simple Ownership & Alternative Report Dialog.
  static Future<void> show(BuildContext context, {required String barcode}) async {
    final payloadController = TextEditingController();
    String reportType = 'OWNERSHIP_UPDATE';

    final surfaceColor = context.surfaceColor;
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: surfaceColor,
            title: Text(
              'Topluluk Etik & Alternatif Bildirimi',
              style: TextStyle(color: textPrimary, fontSize: 16),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<String>(
                  value: reportType,
                  dropdownColor: surfaceColor,
                  isExpanded: true,
                  style: TextStyle(color: textPrimary),
                  items: [
                    DropdownMenuItem(
                      value: 'OWNERSHIP_UPDATE',
                      child: Text('Marka / Şirket Sahipliği Güncellemesi', style: TextStyle(color: textPrimary)),
                    ),
                    DropdownMenuItem(
                      value: 'ALTERNATIVE_SUGGESTION',
                      child: Text('Sağlıklı Yerel Alternatif Önerisi', style: TextStyle(color: textPrimary)),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => reportType = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: payloadController,
                  maxLines: 3,
                  style: TextStyle(color: textPrimary, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: reportType == 'OWNERSHIP_UPDATE'
                        ? 'Görüş veya kanıt belirtin (ör: Çatı şirket satıldı, güncel üretici X)'
                        : 'Alternatif ürün adı, markası ve sağlıklı yönü',
                    hintStyle: TextStyle(color: textSecondary, fontSize: 12),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('İptal', style: TextStyle(color: textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryEmerald,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (payloadController.text.trim().isEmpty) return;
                  await CrowdsourceRepository.queueEthicsOrAlternativeReport(
                    reportType: reportType,
                    barcode: barcode,
                    details: payloadController.text.trim(),
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '⚡ Bildiriminiz çevrimdışı kuyruğa eklendi. İnternete bağlanıldığında doğrulanacaktır.',
                      ),
                      backgroundColor: AppColors.primaryEmerald,
                    ),
                  );
                },
                child: const Text('Gönder'),
              ),
            ],
          ),
        ),
      );
    } finally {
      payloadController.dispose();
    }
  }

  /// Full Product Contribution Modal with Keyboard Padding & Clean Inset.
  static Future<void> showProductContributionModal(
    BuildContext context, {
    String? initialBarcode,
    String? prefilledProductName,
    String? prefilledBrand,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CrowdsourceContributionSheet(
        initialBarcode: initialBarcode,
        prefilledProductName: prefilledProductName,
        prefilledBrand: prefilledBrand,
      ),
    );
  }
}
