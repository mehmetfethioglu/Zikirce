import 'package:flutter/foundation.dart';

enum CuhelaPlanTier {
  monthly(
    sku: 'cuhela_plus_monthly',
    title: 'Aylık Plus',
    fallbackPrice: '₺49,99 / ay',
    subtitle: 'İstediğin zaman iptal edilebilir',
    badge: null,
    isSubscription: true,
    isConsumable: false,
  ),
  yearly(
    sku: 'cuhela_plus_yearly',
    title: 'Yıllık Plus',
    fallbackPrice: '₺349,99 / yıl',
    subtitle: 'Tüm külliyat ve temalar 1 yıl boyunca açık',
    badge: '%45 Avantaj',
    isSubscription: true,
    isConsumable: false,
  ),
  lifetime(
    sku: 'cuhela_plus_lifetime',
    title: 'Ömür Boyu Plus',
    fallbackPrice: '₺699,99',
    subtitle: 'Tek seferlik ödeme, kalıcı tüm haklar',
    badge: 'Tek Seferlik',
    isSubscription: false,
    isConsumable: false,
  ),
  akcePack500(
    sku: 'cuhela_akce_500',
    title: '500 Akçe Sandığı',
    fallbackPrice: '₺39,99',
    subtitle: 'Anında +500 Akçe ile eser & tema aç',
    badge: '+500 Akçe',
    isSubscription: false,
    isConsumable: true,
  );

  const CuhelaPlanTier({
    required this.sku,
    required this.title,
    required this.fallbackPrice,
    required this.subtitle,
    required this.badge,
    required this.isSubscription,
    required this.isConsumable,
  });

  final String sku;
  final String title;
  final String fallbackPrice;
  final String subtitle;
  final String? badge;
  final bool isSubscription;
  final bool isConsumable;

  static CuhelaPlanTier? fromSku(String sku) {
    for (final tier in CuhelaPlanTier.values) {
      if (tier.sku == sku) return tier;
    }
    return null;
  }
}

@immutable
class CuhelaEntitlementState {
  const CuhelaEntitlementState({
    this.isPlusActive = false,
    this.activePlanId,
    this.purchasedSkus = const <String>{},
    this.updatedAtEpochMs = 0,
  });

  factory CuhelaEntitlementState.fromJson(Map<String, dynamic> json) {
    final skus = ((json['purchasedSkus'] as List<dynamic>?) ?? const [])
        .map((e) => e as String)
        .toSet();
    return CuhelaEntitlementState(
      isPlusActive: (json['isPlusActive'] as bool?) ?? false,
      activePlanId: json['activePlanId'] as String?,
      purchasedSkus: Set<String>.unmodifiable(skus),
      updatedAtEpochMs: (json['updatedAtEpochMs'] as int?) ?? 0,
    );
  }

  final bool isPlusActive;
  final String? activePlanId;
  final Set<String> purchasedSkus;
  final int updatedAtEpochMs;

  CuhelaEntitlementState copyWith({
    bool? isPlusActive,
    String? activePlanId,
    bool clearActivePlan = false,
    Set<String>? purchasedSkus,
    int? updatedAtEpochMs,
  }) {
    return CuhelaEntitlementState(
      isPlusActive: isPlusActive ?? this.isPlusActive,
      activePlanId:
          clearActivePlan ? null : (activePlanId ?? this.activePlanId),
      purchasedSkus: purchasedSkus ?? this.purchasedSkus,
      updatedAtEpochMs: updatedAtEpochMs ?? this.updatedAtEpochMs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isPlusActive': isPlusActive,
      'activePlanId': activePlanId,
      'purchasedSkus': purchasedSkus.toList()..sort(),
      'updatedAtEpochMs': updatedAtEpochMs,
    };
  }
}

@immutable
class MonetizationActionResult {
  const MonetizationActionResult({
    required this.success,
    required this.message,
    this.coinsGranted = 0,
    this.entitlement,
  });

  final bool success;
  final String message;
  final int coinsGranted;
  final CuhelaEntitlementState? entitlement;
}
