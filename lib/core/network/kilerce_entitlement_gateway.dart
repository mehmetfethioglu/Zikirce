import '../../features/monetization/domain/kilerce_pro_models.dart';

/// DIP contract allowing monetization domain services to sync cloud entitlements
/// without importing `features/recipes/data/`.
abstract interface class KilerceEntitlementGateway {
  Future<String> getOrCreateAppUserId();

  Future<KilerceEntitlementSnapshot?> fetchEntitlement();

  Future<KilerceEntitlementSnapshot?> redeemPromoCodeOnCloud(String code);

  Future<KilerceEntitlementSnapshot?> recordRewardedAdStepOnCloud();
}

/// Composition-root bridge holding the active [KilerceEntitlementGateway] implementation.
class KilerceEntitlementGatewayBridge {
  const KilerceEntitlementGatewayBridge._();

  static KilerceEntitlementGateway? current;

  static void register(KilerceEntitlementGateway gateway) {
    current = gateway;
  }
}
