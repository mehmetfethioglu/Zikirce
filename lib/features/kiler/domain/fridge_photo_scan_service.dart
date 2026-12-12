import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../monetization/domain/subscription_service.dart';
import '../../ocr/domain/cloud_vision_ocr_service.dart';
import 'kiler_core_models.dart';
import 'kiler_market_sources.dart';
import 'kiler_natural_input.dart';

enum FridgeScanStatus { success, empty, unavailable, requiresPro }

class FridgeDetectedDraft {
  final DraftPantryAddition draft;
  final double confidence;
  final bool selected;

  const FridgeDetectedDraft({
    required this.draft,
    required this.confidence,
    this.selected = true,
  });

  FridgeDetectedDraft copyWith({bool? selected}) {
    return FridgeDetectedDraft(
      draft: draft,
      confidence: confidence,
      selected: selected ?? this.selected,
    );
  }
}

class FridgePhotoScanResult {
  final FridgeScanStatus status;
  final List<FridgeDetectedDraft> items;
  final String message;

  const FridgePhotoScanResult({
    required this.status,
    this.items = const [],
    required this.message,
  });

  bool get requiresProUpgrade => status == FridgeScanStatus.requiresPro;
}

/// Coordinates fridge photo multi-item recognition, daily free preview gating, and pantry draft mapping.
class FridgePhotoScanService {
  FridgePhotoScanService._();
  static final FridgePhotoScanService instance = FridgePhotoScanService._();

  static const String _freeScanDateKey = 'kilerce_fridge_scan_free_date_v1';

  CloudVisionOcrGateway _ocrGateway = CloudVisionOcrService.instance;
  Future<bool> Function() _isProProvider = SubscriptionService.instance.isAdFree;
  DateTime Function() _clock = DateTime.now;

  @visibleForTesting
  void configureForTesting({
    CloudVisionOcrGateway? ocrGateway,
    Future<bool> Function()? isProProvider,
    DateTime Function()? clock,
  }) {
    if (ocrGateway != null) _ocrGateway = ocrGateway;
    if (isProProvider != null) _isProProvider = isProProvider;
    if (clock != null) _clock = clock;
  }

  @visibleForTesting
  void resetForTesting() {
    _ocrGateway = CloudVisionOcrService.instance;
    _isProProvider = SubscriptionService.instance.isAdFree;
    _clock = DateTime.now;
  }

  String _todayIso() {
    final now = _clock();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '${now.year}-$mm-$dd';
  }

  Future<bool> _hasQuota() async {
    if (await _isProProvider()) return true;
    final prefs = await SharedPreferences.getInstance();
    final lastDate = prefs.getString(_freeScanDateKey) ?? '';
    return lastDate != _todayIso();
  }

  Future<void> _recordFreePreviewUsed() async {
    if (await _isProProvider()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_freeScanDateKey, _todayIso());
  }

  /// Pure helper converting cloud vision items into deduplicated, confidence-sorted pantry drafts.
  static List<FridgeDetectedDraft> mapCloudItems(List<CloudFridgeItem> cloudItems) {
    final sorted = List<CloudFridgeItem>.from(cloudItems)
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final byTag = <String, FridgeDetectedDraft>{};
    for (final item in sorted) {
      final zone = StorageZone.fromDb(item.storageZoneCode);
      final parsed = NaturalPantryInputParser.parseBatch(
        item.name,
        fallbackChannel: UnbarcodedSourceChannel.manavPazar,
        overrideZone: zone,
      );
      if (parsed.isEmpty) continue;
      final base = parsed.first;
      if (byTag.containsKey(base.tag)) continue;

      final enriched = base.copyWith(
        unitLabel: item.unitLabel.isNotEmpty ? item.unitLabel : base.unitLabel,
        storageZone: zone,
        shelfDays: item.shelfDays,
      );
      byTag[base.tag] = FridgeDetectedDraft(
        draft: enriched,
        confidence: item.confidence,
        selected: true,
      );
    }
    return byTag.values.toList();
  }

  Future<FridgePhotoScanResult> analyzePhoto(
    Uint8List imageBytes, {
    String mimeType = 'image/jpeg',
  }) async {
    if (!await _hasQuota()) {
      return const FridgePhotoScanResult(
        status: FridgeScanStatus.requiresPro,
        message: 'Günlük 1 ücretsiz dolap fotoğrafı önizlemeni kullandın. Sınırsız tarama için Kilerce Pro’ya geçebilirsin.',
      );
    }

    final cloudItems = await _ocrGateway.analyzeFridgePhotoBytes(
      imageBytes,
      mimeType: mimeType,
    );
    if (cloudItems == null) {
      return const FridgePhotoScanResult(
        status: FridgeScanStatus.unavailable,
        message: 'Bulut görsel tanıma şu an erişilemedi. İnternetini kontrol edip tekrar deneyebilirsin.',
      );
    }

    await _recordFreePreviewUsed();
    final mapped = mapCloudItems(cloudItems);
    if (mapped.isEmpty) {
      return const FridgePhotoScanResult(
        status: FridgeScanStatus.empty,
        message: 'Fotoğrafta net gıda ürünü seçilemedi. Daha aydınlık bir açıdan tekrar çekebilirsin.',
      );
    }

    return FridgePhotoScanResult(
      status: FridgeScanStatus.success,
      items: mapped,
      message: '${mapped.length} ürün dolap fotoğrafından tanındı! Kontrol edip kilere ekleyebilirsin.',
    );
  }
}
