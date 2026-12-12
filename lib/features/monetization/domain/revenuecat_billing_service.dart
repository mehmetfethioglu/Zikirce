import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/kilerce_edge_config.dart';
import 'kilerce_pro_models.dart';
import 'monetization_models.dart';

/// Manages RevenueCat SDK configuration, localized pricing, purchases, and restores.
class RevenueCatBillingService {
  static final RevenueCatBillingService instance = RevenueCatBillingService._();
  RevenueCatBillingService._();

  static const String revenueCatEntitlementId = 'pro';
  static const String keyIsPremium = 'is_premium_user';

  bool _configured = false;
  bool _proActive = false;

  bool get isConfigured => _configured;
  bool get isProActive => _proActive;

  Future<void> initRevenueCat({required String appUserId}) async {
    if (_configured || kIsWeb) return;
    final String apiKey = Platform.isIOS
        ? KilerceEdgeConfig.revenueCatIosKey.trim()
        : KilerceEdgeConfig.revenueCatAndroidKey.trim();
    if (apiKey.isEmpty) return;

    try {
      final cfg = rc.PurchasesConfiguration(apiKey)..appUserID = appUserId;
      await rc.Purchases.configure(cfg);
      _configured = true;
      await syncCustomerInfo();
    } catch (e) {
      debugPrint('RevenueCatBillingService init error: $e');
    }
  }

  Future<bool> syncCustomerInfo() async {
    if (!_configured || kIsWeb) return _proActive;
    try {
      final info = await rc.Purchases.getCustomerInfo();
      _proActive =
          info.entitlements.active.containsKey(revenueCatEntitlementId) ||
          info.entitlements.active.isNotEmpty;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyIsPremium, _proActive);
      return _proActive;
    } catch (e) {
      debugPrint('RevenueCatBillingService sync error: $e');
      return _proActive;
    }
  }

  Future<Map<KilercePlanTier, String>> getLocalizedPlanPrices() async {
    final Map<KilercePlanTier, String> prices = {
      for (final tier in KilercePlanTier.values) tier: tier.fallbackPrice,
    };
    if (!_configured || kIsWeb) return prices;
    try {
      final offerings = await rc.Purchases.getOfferings();
      final packages = offerings.current?.availablePackages ?? const [];
      for (final pkg in packages) {
        final matchedTier =
            KilercePlanTier.fromProductId(pkg.storeProduct.identifier);
        if (matchedTier != null &&
            pkg.storeProduct.priceString.trim().isNotEmpty) {
          prices[matchedTier] = pkg.storeProduct.priceString;
        }
      }
    } catch (e) {
      debugPrint('RevenueCatBillingService prices error: $e');
    }
    return prices;
  }

  Future<PurchaseResult> purchaseProTier(
    KilercePlanTier tier, {
    Future<void> Function()? onCloudSync,
  }) async {
    if (!_configured || kIsWeb) {
      return PurchaseResult(
        success: false,
        message:
            'Mağaza abonelik paketi henüz yapılandırılmadı. Şimdilik 3 kısa reklam izleyerek veya katkı sağlayarak Pro açabilirsiniz.',
      );
    }

    try {
      final offerings = await rc.Purchases.getOfferings();
      final packages = offerings.current?.availablePackages ?? const [];
      rc.Package? targetPkg;
      for (final pkg in packages) {
        if (KilercePlanTier.fromProductId(pkg.storeProduct.identifier) == tier) {
          targetPkg = pkg;
          break;
        }
      }
      if (targetPkg == null) {
        return PurchaseResult(
          success: false,
          message: '${tier.title} paketi mağazada bulunamadı.',
        );
      }

      await rc.Purchases.purchase(rc.PurchaseParams.package(targetPkg));
      final bool isActive = await syncCustomerInfo();
      if (isActive && onCloudSync != null) {
        await onCloudSync();
      }
      return PurchaseResult(
        success: isActive,
        message: isActive
            ? '🎉 Kilerce Pro (${tier.title}) aktifleştirildi!'
            : 'Satın alma işleniyor, lütfen birkaç saniye bekleyin.',
      );
    } on PlatformException catch (e) {
      final code = rc.PurchasesErrorHelper.getErrorCode(e);
      if (code == rc.PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseResult(
          success: false,
          userCancelled: true,
          message: 'Satın alma iptal edildi.',
        );
      }
      return PurchaseResult(
        success: false,
        message: 'Satın alma tamamlanamadı: ${e.message ?? e.code}',
      );
    } catch (e) {
      return PurchaseResult(
        success: false,
        message: 'Satın alma hatası: $e',
      );
    }
  }

  Future<PurchaseResult> restoreProPurchases({
    Future<void> Function()? onCloudSync,
  }) async {
    if (!_configured || kIsWeb) {
      return PurchaseResult(
        success: false,
        message: 'Mağaza geri yükleme yalnızca aktif iOS/Android mağaza sürümünde çalışır.',
      );
    }
    try {
      final info = await rc.Purchases.restorePurchases();
      _proActive =
          info.entitlements.active.containsKey(revenueCatEntitlementId) ||
          info.entitlements.active.isNotEmpty;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyIsPremium, _proActive);
      if (_proActive && onCloudSync != null) {
        await onCloudSync();
      }
      return PurchaseResult(
        success: _proActive,
        message: _proActive
            ? '✅ Kilerce Pro aboneliğiniz başarıyla geri yüklendi!'
            : 'Aktif bir Kilerce Pro aboneliği bulunamadı.',
      );
    } catch (e) {
      return PurchaseResult(
        success: false,
        message: 'Geri yükleme hatası: $e',
      );
    }
  }
}
