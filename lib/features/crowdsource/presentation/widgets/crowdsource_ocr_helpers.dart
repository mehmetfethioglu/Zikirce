import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../ocr/domain/cloud_vision_ocr_service.dart';
import '../../domain/crowdsource_repository.dart';

/// Captures a packaging or ingredients photo and runs OCR + confirmation dialog.
Future<void> captureCrowdsourcePhotoAndPerformOcr(
  BuildContext context, {
  required String mode,
  required TextEditingController nameController,
  required TextEditingController brandController,
  required TextEditingController ingredientsController,
  required VoidCallback onSuccess,
}) async {
  try {
    final image = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 82,
    );
    if (image == null) return;

    final bytes = await image.readAsBytes();
    final extraction = await CrowdsourceRepository.extractLabelText(
      imageBytes: bytes,
      filePath: image.path,
      mode: mode,
    );
    if (!context.mounted) return;

    if (extraction.rawText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '⚠️ Çekilen fotoğraftan okunaklı metin okunamadı. Lütfen etiketi net ve aydınlık ortamda tekrar çekin.',
          ),
          backgroundColor: AppColors.dangerRed,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    final confirmed = await showCrowdsourceOcrConfirmationDialog(
      context,
      initialText: extraction.rawText,
      modeTitle: mode == 'PACKAGING' ? 'Ambalaj Metni' : 'İçindekiler Etiket Metni',
    );
    if (!context.mounted) return;
    if (confirmed == null || confirmed.isEmpty) {
      await captureCrowdsourcePhotoAndPerformOcr(
        context,
        mode: mode,
        nameController: nameController,
        brandController: brandController,
        ingredientsController: ingredientsController,
        onSuccess: onSuccess,
      );
      return;
    }

    onSuccess();
    _applyConfirmedOcrText(
      context,
      mode: mode,
      confirmedText: confirmed,
      cloudResult: extraction.cloudResult,
      usedCloudPackaging: extraction.usedCloudPackaging,
      nameController: nameController,
      brandController: brandController,
      ingredientsController: ingredientsController,
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kamera veya Metin Okuma Hatası: $e'), backgroundColor: AppColors.dangerRed),
      );
    }
  }
}

void _applyConfirmedOcrText(
  BuildContext context, {
  required String mode,
  required String confirmedText,
  required CloudProductLabelResult? cloudResult,
  required bool usedCloudPackaging,
  required TextEditingController nameController,
  required TextEditingController brandController,
  required TextEditingController ingredientsController,
}) {
  if (mode == 'PACKAGING') {
    final lines = confirmedText.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    if (usedCloudPackaging && lines.length >= 2) {
      brandController.text = lines.first;
      nameController.text = lines.sublist(1).join(' ');
    } else {
      nameController.text = confirmedText.replaceAll('\n', ' ');
      if (lines.isNotEmpty) brandController.text = lines.first;
    }
    if (cloudResult != null && cloudResult.ingredientsText.isNotEmpty && ingredientsController.text.isEmpty) {
      ingredientsController.text = cloudResult.ingredientsText;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📸 Ambalaj metni onaylandı ve aktarıldı: "${lines.first}"'),
        backgroundColor: AppColors.primaryEmerald,
        duration: const Duration(seconds: 3),
      ),
    );
    return;
  }

  ingredientsController.text = confirmedText;
  if (cloudResult != null) {
    if (brandController.text.isEmpty && cloudResult.brand.isNotEmpty) brandController.text = cloudResult.brand;
    if (nameController.text.isEmpty && cloudResult.productName.isNotEmpty) nameController.text = cloudResult.productName;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('📸 İçindekiler metni onaylandı ve aktarıldı (${confirmedText.length} karakter).'),
      backgroundColor: AppColors.primaryEmerald,
      duration: const Duration(seconds: 3),
    ),
  );
}

Future<String?> showCrowdsourceOcrConfirmationDialog(
  BuildContext context, {
  required String initialText,
  required String modeTitle,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _OcrTextConfirmationDialog(
      initialText: initialText,
      modeTitle: modeTitle,
    ),
  );
}

class _OcrTextConfirmationDialog extends StatefulWidget {
  final String initialText;
  final String modeTitle;

  const _OcrTextConfirmationDialog({
    required this.initialText,
    required this.modeTitle,
  });

  @override
  State<_OcrTextConfirmationDialog> createState() => _OcrTextConfirmationDialogState();
}

class _OcrTextConfirmationDialogState extends State<_OcrTextConfirmationDialog> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.crop_rotate, color: AppColors.primaryMint, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'OCR Taraması & Metin Kırpma',
              style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.modeTitle} fotoğraftan başarıyla okundu. İstemediğiniz dış metinleri (adres, slogan vb.) silebilir veya onaylayabilirsiniz:',
            style: TextStyle(color: context.textSecondaryColor, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            maxLines: 6,
            style: TextStyle(color: context.textPrimaryColor, fontSize: 13, height: 1.4),
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primaryEmerald, width: 1.5),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Yeniden Çek', style: TextStyle(color: context.textSecondaryColor)),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryEmerald,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.check, size: 18),
          label: const Text('Metni Onayla & Aktar', style: TextStyle(fontWeight: FontWeight.bold)),
          onPressed: () => Navigator.pop(context, _textController.text.trim()),
        ),
      ],
    );
  }
}
