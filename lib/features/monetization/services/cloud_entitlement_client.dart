import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/cloud_config.dart';
import '../../../data/services/cloud_sync_service.dart';
import '../domain/monetization_models.dart';

abstract interface class CloudEntitlementClient {
  Future<CuhelaEntitlementState?> fetchEntitlement();

  Future<CuhelaEntitlementState?> verifyPurchase({
    required String sku,
    required String platform,
    required String verificationData,
  });
}

class NoopCloudEntitlementClient implements CloudEntitlementClient {
  const NoopCloudEntitlementClient();

  @override
  Future<CuhelaEntitlementState?> fetchEntitlement() async => null;

  @override
  Future<CuhelaEntitlementState?> verifyPurchase({
    required String sku,
    required String platform,
    required String verificationData,
  }) async =>
      null;
}

class HttpCloudEntitlementClient implements CloudEntitlementClient {
  HttpCloudEntitlementClient({
    required http.Client httpClient,
    required CloudSyncService cloudSyncService,
    CloudConfig cloudConfig = CloudConfig.production,
  })  : _client = httpClient,
        _cloudSync = cloudSyncService,
        _config = cloudConfig;

  final http.Client _client;
  final CloudSyncService _cloudSync;
  final CloudConfig _config;

  @override
  Future<CuhelaEntitlementState?> fetchEntitlement() async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) return null;
    try {
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/entitlement');
      final resp = await _client
          .get(uri, headers: _cloudSync.buildAuthHeaders())
          .timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return null;
      return _parseState(resp.body);
    } on Exception catch (error) {
      debugPrint('Cloud entitlement fetch skipped: $error');
      return null;
    }
  }

  @override
  Future<CuhelaEntitlementState?> verifyPurchase({
    required String sku,
    required String platform,
    required String verificationData,
  }) async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) return null;
    try {
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/entitlement/verify');
      final resp = await _client
          .post(
            uri,
            headers: _cloudSync.buildAuthHeaders(),
            body: jsonEncode({
              'sku': sku,
              'platform': platform,
              'verificationData': verificationData,
            }),
          )
          .timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return null;
      return _parseState(resp.body);
    } on Exception catch (error) {
      debugPrint('Cloud entitlement verify skipped: $error');
      return null;
    }
  }

  CuhelaEntitlementState? _parseState(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is! Map<String, dynamic>) return null;
      final activePlan = decoded['activePlanId'] as String?;
      return CuhelaEntitlementState(
        isPlusActive: (decoded['isPlusActive'] as bool?) ?? false,
        activePlanId: activePlan,
        purchasedSkus: activePlan == null ? const <String>{} : {activePlan},
        expiresAtEpochMs: (decoded['expiresAt'] as num?)?.toInt(),
        verificationSource:
            (decoded['verifiedSource'] as String?) ?? 'cloud',
        updatedAtEpochMs: (decoded['updatedAt'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      );
    } on FormatException {
      return null;
    }
  }
}
