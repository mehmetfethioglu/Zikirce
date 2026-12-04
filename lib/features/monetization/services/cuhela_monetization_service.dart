import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/monetization_models.dart';
import 'cloud_entitlement_client.dart';

/// Dependency Inversion contract for Cühela Plus IAP & SHA-256 sealed vault.
abstract interface class CuhelaMonetizationService {
  Future<CuhelaEntitlementState> loadEntitlement();
  Future<void> initializeStore({
    required void Function(CuhelaEntitlementState updated, int coinsGranted, String msg)
        onUpdate,
    required void Function(String message) onError,
  });
  Future<MonetizationActionResult> purchase(CuhelaPlanTier tier);
  Future<MonetizationActionResult> restorePurchases();
  String localizedPriceFor(CuhelaPlanTier tier);
  void dispose();
}

class NoopCuhelaMonetizationService implements CuhelaMonetizationService {
  const NoopCuhelaMonetizationService();

  @override
  Future<CuhelaEntitlementState> loadEntitlement() async =>
      const CuhelaEntitlementState();

  @override
  Future<void> initializeStore({
    required void Function(CuhelaEntitlementState updated, int coinsGranted, String msg)
        onUpdate,
    required void Function(String message) onError,
  }) async {}

  @override
  Future<MonetizationActionResult> purchase(CuhelaPlanTier tier) async {
    return const MonetizationActionResult(
      success: false,
      message: 'Mağaza test modunda devre dışı.',
    );
  }

  @override
  Future<MonetizationActionResult> restorePurchases() async {
    return const MonetizationActionResult(
      success: false,
      message: 'Geri yüklenecek satın alma bulunamadı.',
    );
  }

  @override
  String localizedPriceFor(CuhelaPlanTier tier) => tier.fallbackPrice;

  @override
  void dispose() {}
}

class StoreCuhelaMonetizationService implements CuhelaMonetizationService {
  StoreCuhelaMonetizationService({
    required SharedPreferences sharedPreferences,
    InAppPurchase? iapClient,
    this.cloudClient = const NoopCloudEntitlementClient(),
  })  : _prefs = sharedPreferences,
        _iap = iapClient;

  static const String vaultPrefsKey = 'cuhela_entitlement_vault_v1';
  static const String _sealSalt = 'Cuhela_Akarworks_v4.3_Entitlement_Seal_2026';

  final SharedPreferences _prefs;
  final InAppPurchase? _iap;
  final CloudEntitlementClient cloudClient;

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final Map<String, ProductDetails> _products = {};
  CuhelaEntitlementState _cached = const CuhelaEntitlementState();
  bool _storeReady = false;
  void Function(CuhelaEntitlementState updated, int coinsGranted, String msg)?
      _onUpdate;
  void Function(String message)? _onError;

  static String computeSignature(String payloadJson) {
    return sha256.convert(utf8.encode('$_sealSalt|$payloadJson')).toString();
  }

  Future<void> saveEntitlement(CuhelaEntitlementState state) async {
    final payload = jsonEncode(state.toJson());
    final envelope = jsonEncode({
      'payload': payload,
      'sig': computeSignature(payload),
    });
    await _prefs.setString(vaultPrefsKey, envelope);
    _cached = state;
  }

  @override
  Future<CuhelaEntitlementState> loadEntitlement() async {
    final raw = _prefs.getString(vaultPrefsKey);
    if (raw == null || raw.isEmpty) {
      _cached = const CuhelaEntitlementState();
      return _cached;
    }
    try {
      final env = jsonDecode(raw);
      if (env is! Map<String, dynamic>) return const CuhelaEntitlementState();
      final payload = env['payload'];
      final sig = env['sig'];
      if (payload is! String || sig is! String) {
        return const CuhelaEntitlementState();
      }
      if (sig != computeSignature(payload)) {
        debugPrint('StoreCuhelaMonetizationService: tampered vault ignored');
        return const CuhelaEntitlementState();
      }
      final parsed = jsonDecode(payload);
      if (parsed is! Map<String, dynamic>) return const CuhelaEntitlementState();
      var loaded = CuhelaEntitlementState.fromJson(parsed);
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (loaded.isExpiredAt(nowMs)) {
        loaded = loaded.copyWith(
          isPlusActive: false,
          clearActivePlan: true,
          updatedAtEpochMs: nowMs,
        );
        await saveEntitlement(loaded);
      }
      _cached = loaded;
      return _cached;
    } on Exception catch (error) {
      debugPrint('Failed to load entitlement vault: $error');
      return const CuhelaEntitlementState();
    }
  }

  @override
  Future<void> initializeStore({
    required void Function(CuhelaEntitlementState updated, int coinsGranted, String msg)
        onUpdate,
    required void Function(String message) onError,
  }) async {
    _onUpdate = onUpdate;
    _onError = onError;
    if (_storeReady) return;
    unawaited(_syncRemoteEntitlement());
    final iap = _iap ?? InAppPurchase.instance;
    try {
      final available = await iap.isAvailable();
      if (!available) return;
      _subscription ??= iap.purchaseStream.listen(
        (purchases) => unawaited(_handlePurchases(purchases, iap)),
        onError: (Object err) => _onError?.call('Mağaza bağlantı hatası: $err'),
      );
      final skus = CuhelaPlanTier.values.map((e) => e.sku).toSet();
      final response = await iap.queryProductDetails(skus);
      for (final p in response.productDetails) {
        _products[p.id] = p;
      }
      _storeReady = true;
    } on Exception catch (error) {
      debugPrint('Store init skipped: $error');
    }
  }

  Future<void> _handlePurchases(
    List<PurchaseDetails> purchases,
    InAppPurchase iap,
  ) async {
    for (final p in purchases) {
      if (p.status == PurchaseStatus.error) {
        _onError?.call(p.error?.message ?? 'Satın alma tamamlanamadı.');
      } else if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        final tier = CuhelaPlanTier.fromSku(p.productID);
        if (tier != null) {
          if (tier.isConsumable) {
            _onUpdate?.call(_cached, 500, '+500 Akçe hesabına eklendi!');
          } else {
            final nowMs = DateTime.now().millisecondsSinceEpoch;
            final duration = tier.subscriptionDuration;
            final localExpiresAt =
                duration == null ? null : nowMs + duration.inMilliseconds;
            final rawServerToken =
                p.verificationData.serverVerificationData.trim();
            final rawLocalToken =
                p.verificationData.localVerificationData.trim();
            final receiptData = rawServerToken.isNotEmpty
                ? rawServerToken
                : (rawLocalToken.isNotEmpty
                    ? rawLocalToken
                    : (p.purchaseID ?? '${tier.sku}_$nowMs'));
            final platformName =
                (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
                    ? 'ios'
                    : 'android';

            final verified = await cloudClient.verifyPurchase(
              sku: tier.sku,
              platform: platformName,
              verificationData: receiptData,
            );
            final mergedSkus = {..._cached.purchasedSkus, tier.sku};
            final next = verified != null && verified.isEffectivelyActiveAt(nowMs)
                ? verified.copyWith(
                    purchasedSkus: {...mergedSkus, ...verified.purchasedSkus},
                  )
                : _cached.copyWith(
                    isPlusActive: true,
                    activePlanId: tier.sku,
                    purchasedSkus: mergedSkus,
                    expiresAtEpochMs: localExpiresAt,
                    clearExpiresAt: localExpiresAt == null,
                    verificationSource: 'store_local',
                    updatedAtEpochMs: nowMs,
                  );
            await saveEntitlement(next);
            _onUpdate?.call(next, 0, '${tier.title} aktifleştirildi!');
          }
        }
      }
      if (p.pendingCompletePurchase) {
        await iap.completePurchase(p);
      }
    }
  }

  @override
  Future<MonetizationActionResult> purchase(CuhelaPlanTier tier) async {
    final iap = _iap ?? InAppPurchase.instance;
    final product = _products[tier.sku];
    if (!_storeReady || product == null) {
      return const MonetizationActionResult(
        success: false,
        message: 'Mağaza ürünü şu an hazır değil; lütfen Google Play / App Store bağlantısını kontrol et.',
      );
    }
    try {
      final param = PurchaseParam(productDetails: product);
      final started = tier.isConsumable
          ? await iap.buyConsumable(purchaseParam: param)
          : await iap.buyNonConsumable(purchaseParam: param);
      return MonetizationActionResult(
        success: started,
        message: started
            ? '${tier.title} mağaza onayı bekleniyor...'
            : 'Satın alma başlatılamadı.',
      );
    } on Exception catch (error) {
      return MonetizationActionResult(
        success: false,
        message: 'Satın alma hatası: $error',
      );
    }
  }

  @override
  Future<MonetizationActionResult> restorePurchases() async {
    final iap = _iap ?? InAppPurchase.instance;
    try {
      final available = await iap.isAvailable();
      if (!available) {
        return const MonetizationActionResult(
          success: false,
          message: 'Mağaza servisine ulaşılamadı.',
        );
      }
      await iap.restorePurchases();
      return MonetizationActionResult(
        success: true,
        message: 'Önceki satın alımlar mağazadan sorgulanıyor...',
        entitlement: _cached,
      );
    } on Exception catch (error) {
      return MonetizationActionResult(
        success: false,
        message: 'Geri yükleme başarısız: $error',
      );
    }
  }

  @override
  String localizedPriceFor(CuhelaPlanTier tier) {
    return _products[tier.sku]?.price ?? tier.fallbackPrice;
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  Future<void> _syncRemoteEntitlement() async {
    final remote = await cloudClient.fetchEntitlement();
    if (remote == null) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (remote.isEffectivelyActiveAt(nowMs)) {
      final changed = !_cached.isPlusActive ||
          _cached.activePlanId != remote.activePlanId ||
          _cached.expiresAtEpochMs != remote.expiresAtEpochMs;
      if (!changed) return;
      final merged = remote.copyWith(
        purchasedSkus: {..._cached.purchasedSkus, ...remote.purchasedSkus},
      );
      await saveEntitlement(merged);
      _onUpdate?.call(merged, 0, 'Cühela Plus hesabınla eşitlendi!');
      return;
    }
    if (!remote.isPlusActive &&
        _cached.isPlusActive &&
        _cached.expiresAtEpochMs != null &&
        remote.verificationSource != 'none') {
      final expired = _cached.copyWith(
        isPlusActive: false,
        clearActivePlan: true,
        updatedAtEpochMs: nowMs,
      );
      await saveEntitlement(expired);
      _onUpdate?.call(expired, 0, 'Cühela Plus aboneliğinin süresi doldu.');
    }
  }
}
