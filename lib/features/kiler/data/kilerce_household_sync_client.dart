import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/config/kilerce_edge_config.dart';
import '../../../core/network/kilerce_edge_auth.dart';
import '../domain/household_sync_gateway.dart';
import '../domain/household_sync_models.dart';

/// Cloudflare Edge Worker client implementing [HouseholdSyncGateway].
class KilerceHouseholdSyncClient implements HouseholdSyncGateway {
  KilerceHouseholdSyncClient._();
  static final KilerceHouseholdSyncClient instance = KilerceHouseholdSyncClient._();

  static const Duration _timeout = Duration(seconds: 8);

  Future<Map<String, String>> _signedHeaders({
    required String method,
    required String pathAndQuery,
    String body = '',
  }) async {
    final userId = await KilerceEdgeAuth.getOrCreateAppUserId();
    final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'X-Kilerce-User-Id': userId,
    };
    if (KilerceEdgeConfig.hasHmacSecret) {
      headers['X-OrganicScore-Timestamp'] = '$ts';
      headers['X-OrganicScore-Signature'] = KilerceEdgeAuth.signCanonicalRequest(
        secret: KilerceEdgeConfig.hmacSecret,
        timestampSec: ts,
        method: method,
        wirePathAndQuery: pathAndQuery,
        body: body,
      );
    }
    return headers;
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final body = jsonEncode(payload);
    final headers = await _signedHeaders(
      method: 'POST',
      pathAndQuery: path,
      body: body,
    );
    final uri = Uri.parse('${KilerceEdgeConfig.apiBaseUrl}$path');
    final resp = await http.post(uri, headers: headers, body: body).timeout(_timeout);
    return _decodeResponse(resp);
  }

  Future<Map<String, dynamic>> _getJson(String pathAndQuery) async {
    final headers = await _signedHeaders(
      method: 'GET',
      pathAndQuery: pathAndQuery,
    );
    final uri = Uri.parse('${KilerceEdgeConfig.apiBaseUrl}$pathAndQuery');
    final resp = await http.get(uri, headers: headers).timeout(_timeout);
    return _decodeResponse(resp);
  }

  Map<String, dynamic> _decodeResponse(http.Response resp) {
    Map<String, dynamic> decoded = const {};
    if (resp.body.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(resp.body);
        if (raw is Map<String, dynamic>) decoded = raw;
      } on FormatException {
        throw HouseholdSyncException(
          'Sunucudan geçersiz yanıt alındı (${resp.statusCode}).',
          statusCode: resp.statusCode,
        );
      }
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return decoded;
    }

    final serverMsg = decoded['message'] as String?;
    final errorCode = decoded['error'] as String?;
    if (resp.statusCode == 404 || errorCode == 'HOUSEHOLD_NOT_FOUND') {
      throw HouseholdSyncException(
        serverMsg ?? 'Bu davet koduna ait bir ev bulunamadı.',
        statusCode: resp.statusCode,
      );
    }
    if (resp.statusCode == 403 || errorCode == 'NOT_A_MEMBER') {
      throw HouseholdSyncException(
        serverMsg ?? 'Bu eve erişim yetkiniz bulunmuyor.',
        statusCode: resp.statusCode,
      );
    }
    throw HouseholdSyncException(
      serverMsg ?? 'Hane eşitlemesi şu an tamamlanamadı (${resp.statusCode}).',
      statusCode: resp.statusCode,
    );
  }

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> createHousehold({
    required String name,
    required String displayName,
    required HouseholdSyncPayload initialSnapshot,
  }) async {
    final json = await _postJson('/api/household/create', {
      'name': name,
      'display_name': displayName,
      'snapshot': initialSnapshot.toJson(),
    });
    return (
      info: HouseholdInfo.fromServerPayload(json),
      snapshot: HouseholdSyncPayload.fromJson(
        (json['snapshot'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> joinHousehold({
    required String inviteCode,
    required String displayName,
  }) async {
    final json = await _postJson('/api/household/join', {
      'invite_code': inviteCode.trim().toUpperCase(),
      'display_name': displayName,
    });
    return (
      info: HouseholdInfo.fromServerPayload(json),
      snapshot: HouseholdSyncPayload.fromJson(
        (json['snapshot'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  @override
  Future<void> leaveHousehold(String householdId) async {
    await _postJson('/api/household/leave', {'household_id': householdId});
  }

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> fetchState(
    String householdId,
  ) async {
    final encodedId = Uri.encodeQueryComponent(householdId);
    final json = await _getJson('/api/household/state?household_id=$encodedId');
    return (
      info: HouseholdInfo.fromServerPayload(json),
      snapshot: HouseholdSyncPayload.fromJson(
        (json['snapshot'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> syncSnapshot({
    required String householdId,
    required HouseholdSyncPayload localSnapshot,
  }) async {
    final json = await _postJson('/api/household/sync', {
      'household_id': householdId,
      'snapshot': localSnapshot.toJson(),
    });
    return (
      info: HouseholdInfo.fromServerPayload(json),
      snapshot: HouseholdSyncPayload.fromJson(
        (json['snapshot'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}
