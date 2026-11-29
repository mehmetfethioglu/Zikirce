import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../progress/state/progress_controller.dart';
import '../domain/monetization_models.dart';
import '../services/cuhela_monetization_service.dart';

@immutable
class MonetizationState {
  const MonetizationState({
    required this.entitlement,
    this.isBusy = false,
    this.statusMessage,
  });

  final CuhelaEntitlementState entitlement;
  final bool isBusy;
  final String? statusMessage;

  MonetizationState copyWith({
    CuhelaEntitlementState? entitlement,
    bool? isBusy,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return MonetizationState(
      entitlement: entitlement ?? this.entitlement,
      isBusy: isBusy ?? this.isBusy,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

final monetizationControllerProvider =
    StateNotifierProvider<MonetizationController, MonetizationState>((ref) {
  final service = ref.watch(monetizationServiceProvider);
  final controller = MonetizationController(
    parentRef: ref,
    monetizationService: service,
  );
  unawaited(controller.init());
  return controller;
});

class MonetizationController extends StateNotifier<MonetizationState> {
  MonetizationController({
    required Ref parentRef,
    required CuhelaMonetizationService monetizationService,
  })  : _ref = parentRef,
        _service = monetizationService,
        super(const MonetizationState(entitlement: CuhelaEntitlementState()));

  final Ref _ref;
  final CuhelaMonetizationService _service;

  Future<void> init() async {
    final loaded = await _service.loadEntitlement();
    if (!mounted) return;
    state = state.copyWith(entitlement: loaded);
    await _service.initializeStore(
      onUpdate: (updated, coinsGranted, msg) {
        if (!mounted) return;
        state = state.copyWith(
          entitlement: updated,
          isBusy: false,
          statusMessage: msg,
        );
        if (coinsGranted > 0) {
          unawaited(
            _ref.read(progressControllerProvider.notifier).grantPurchasedCoins(coinsGranted),
          );
        }
      },
      onError: (msg) {
        if (!mounted) return;
        state = state.copyWith(isBusy: false, statusMessage: msg);
      },
    );
  }

  String priceFor(CuhelaPlanTier tier) => _service.localizedPriceFor(tier);

  Future<MonetizationActionResult> purchase(CuhelaPlanTier tier) async {
    state = state.copyWith(isBusy: true, clearStatus: true);
    final res = await _service.purchase(tier);
    if (!mounted) return res;
    state = state.copyWith(
      isBusy: false,
      statusMessage: res.message,
      entitlement: res.entitlement ?? state.entitlement,
    );
    if (res.coinsGranted > 0) {
      await _ref
          .read(progressControllerProvider.notifier)
          .grantPurchasedCoins(res.coinsGranted);
    }
    return res;
  }

  Future<MonetizationActionResult> restorePurchases() async {
    state = state.copyWith(isBusy: true, clearStatus: true);
    final res = await _service.restorePurchases();
    if (!mounted) return res;
    state = state.copyWith(
      isBusy: false,
      statusMessage: res.message,
      entitlement: res.entitlement ?? state.entitlement,
    );
    return res;
  }
}
