import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/config/cloud_config.dart';
import '../models/group_models.dart';
import 'cloud_sync_service.dart';

abstract interface class StudyGroupService {
  Future<List<StudyGroupSummary>> fetchMyGroups(String dateKey);
  Future<StudyGroupActionResult> createGroup(String name);
  Future<StudyGroupActionResult> joinGroup(String code);
  Future<StudyGroupActionResult> leaveGroup(String code);
}

class NoopStudyGroupService implements StudyGroupService {
  const NoopStudyGroupService();

  @override
  Future<List<StudyGroupSummary>> fetchMyGroups(String dateKey) async =>
      const [];

  @override
  Future<StudyGroupActionResult> createGroup(String name) async =>
      const StudyGroupActionResult(
        ok: false,
        message: 'Çevrimdışı modda ders halkası kurulamaz.',
      );

  @override
  Future<StudyGroupActionResult> joinGroup(String code) async =>
      const StudyGroupActionResult(
        ok: false,
        message: 'Çevrimdışı modda ders halkasına katılınamaz.',
      );

  @override
  Future<StudyGroupActionResult> leaveGroup(String code) async =>
      const StudyGroupActionResult(
        ok: false,
        message: 'Çevrimdışı modda işlem yapılamaz.',
      );
}

class HttpStudyGroupService implements StudyGroupService {
  HttpStudyGroupService({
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
  Future<List<StudyGroupSummary>> fetchMyGroups(String dateKey) async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) return const [];
    try {
      final uri = Uri.parse(
        '${_config.apiBaseUrl}/v1/groups/mine?date=${Uri.encodeQueryComponent(dateKey)}',
      );
      final resp = await _client
          .get(uri, headers: _cloudSync.buildAuthHeaders())
          .timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return const [];
      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) return const [];
      final rawGroups = (decoded['groups'] as List<dynamic>?) ?? const [];
      return rawGroups
          .whereType<Map<String, dynamic>>()
          .map(StudyGroupSummary.fromJson)
          .toList(growable: false);
    } on Exception catch (error) {
      debugPrint('Failed to fetch study groups: $error');
      return const [];
    }
  }

  @override
  Future<StudyGroupActionResult> createGroup(String name) async {
    return _postAction('/v1/groups/create', {
      'name': name.trim(),
      'nickname': _cloudSync.identity.nickname,
    }, successMessage: 'Ders halkası kuruldu!');
  }

  @override
  Future<StudyGroupActionResult> joinGroup(String code) async {
    return _postAction('/v1/groups/join', {
      'groupCode': code.trim().toUpperCase(),
      'nickname': _cloudSync.identity.nickname,
    }, successMessage: 'Ders halkasına katıldın!');
  }

  @override
  Future<StudyGroupActionResult> leaveGroup(String code) async {
    return _postAction('/v1/groups/leave', {
      'groupCode': code.trim().toUpperCase(),
    }, successMessage: 'Ders halkasından ayrıldın.');
  }

  Future<StudyGroupActionResult> _postAction(
    String path,
    Map<String, dynamic> body, {
    required String successMessage,
  }) async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) {
      return const StudyGroupActionResult(
        ok: false,
        message: 'Bulut bağlantısı kapalı.',
      );
    }
    try {
      final uri = Uri.parse('${_config.apiBaseUrl}$path');
      final resp = await _client
          .post(
            uri,
            headers: _cloudSync.buildAuthHeaders(),
            body: jsonEncode(body),
          )
          .timeout(_config.requestTimeout);
      final decoded = _tryDecode(resp.body);
      if (resp.statusCode == 200) {
        return StudyGroupActionResult(
          ok: true,
          message: successMessage,
          groupCode: decoded?['groupCode'] as String?,
          groupName: decoded?['name'] as String?,
        );
      }
      final errObj = decoded?['error'];
      final msg = errObj is Map<String, dynamic>
          ? errObj['message'] as String?
          : null;
      return StudyGroupActionResult(
        ok: false,
        message: msg ?? 'İşlem başarısız (${resp.statusCode}).',
      );
    } on Exception catch (error) {
      debugPrint('Study group action failed ($path): $error');
      return const StudyGroupActionResult(
        ok: false,
        message: 'Bağlantı sağlanamadı. Lütfen internetinizi kontrol edin.',
      );
    }
  }

  Map<String, dynamic>? _tryDecode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
}
