import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic>? _cachedDeviceBackup;

void clearCachedDeviceBackup() {
  _cachedDeviceBackup = null;
}

int parseReconcileInt(dynamic value, int fallback) {
  if (value == null) return fallback;
  if (value is num) return value.toInt();
  final s = value.toString().trim();
  return int.tryParse(s) ?? (double.tryParse(s)?.toInt() ?? fallback);
}

int? tryParseReconcileInt(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  final s = value.toString().trim();
  return int.tryParse(s) ?? double.tryParse(s)?.toInt();
}

/// Cihaz hafızasındaki en güncel Zikirce yedeğini bulur ve JSON olarak okur.
Future<Map<String, dynamic>?> findLatestBackupJsonOnDevice({
  bool forceRefresh = false,
}) async {
  if (!forceRefresh && _cachedDeviceBackup != null) {
    return _cachedDeviceBackup;
  }
  try {
    final candidateDirs = <Directory>[
      if (Platform.isAndroid) ...[
        Directory('/sdcard/Download'),
        Directory('/storage/emulated/0/Download'),
      ],
    ];
    try {
      candidateDirs.add(await getApplicationDocumentsDirectory());
    } catch (e) {
      debugPrint('[data_reconciliation_service.dart] suppressed error: $e');
    }

    final files = <File>[];
    for (final dir in candidateDirs) {
      if (!dir.existsSync()) continue;
      try {
        await for (final entity in dir.list()) {
          if (entity is File) {
            final name = p.basename(entity.path);
            if (name.startsWith('Zikirce_') && name.endsWith('.json')) {
              files.add(entity);
            }
          }
        }
      } catch (e) {
        debugPrint('[data_reconciliation_service.dart] suppressed error: $e');
      }
    }
    if (files.isEmpty) return null;

    final withDates = await Future.wait(
      files.map((f) async => (file: f, date: await f.lastModified())),
    );
    withDates.sort((a, b) => b.date.compareTo(a.date));

    for (final item in withDates) {
      final decoded = await _tryDecodeBackupFile(item.file);
      if (decoded != null) {
        _cachedDeviceBackup = decoded;
        return decoded;
      }
    }
  } catch (e) {
    debugPrint('[DataReconciliationService] findLatestBackupJsonOnDevice error: $e');
  }
  return null;
}

Future<Map<String, dynamic>?> _tryDecodeBackupFile(File file) async {
  try {
    final stat = await file.stat();
    if (stat.size > 5 * 1024 * 1024) return null;
    final text = await file.readAsString();
    final dynamic decoded =
        text.length > 50000 ? await compute(jsonDecode, text) : jsonDecode(text);
    if (decoded is Map<String, dynamic> &&
        (decoded.containsKey('KazaPrayers') ||
            decoded.containsKey('Zikirler') ||
            decoded.containsKey('AppSettings'))) {
      debugPrint('[DataReconciliationService] En güncel cihaz yedeği bulundu: ${file.path}');
      return decoded;
    }
  } catch (e) {
    debugPrint('[data_reconciliation_service.dart] suppressed error: $e');
  }
  return null;
}

/// Külliyat kitap ilerlemelerini çakışmasız birleştirir.
Future<void> mergeKulliyatBookshelfJson(
  SharedPreferences prefs,
  String remoteRaw,
) async {
  try {
    const prefsKey = 'zikirce_tahrir_bookshelf_v2';
    final localRaw = prefs.getString(prefsKey) ?? '';
    final remoteList = jsonDecode(remoteRaw);
    if (remoteList is! List) return;
    if (localRaw.isEmpty) {
      await prefs.setString(prefsKey, remoteRaw);
      return;
    }
    final localList = jsonDecode(localRaw);
    if (localList is! List) {
      await prefs.setString(prefsKey, remoteRaw);
      return;
    }

    final mergedById = <String, Map<String, dynamic>>{};
    for (final item in localList) {
      if (item is Map<String, dynamic> && item['id'] is String) {
        mergedById[item['id'] as String] = Map<String, dynamic>.from(item);
      }
    }
    for (final rItem in remoteList) {
      if (rItem is! Map<String, dynamic> || rItem['id'] is! String) continue;
      final id = rItem['id'] as String;
      final lItem = mergedById[id];
      if (lItem == null) {
        mergedById[id] = Map<String, dynamic>.from(rItem);
        continue;
      }
      final lStarted = lItem['hasStartedReading'] == true;
      final rStarted = rItem['hasStartedReading'] == true;
      final lPage = parseReconcileInt(lItem['currentPage'], 1);
      final rPage = parseReconcileInt(rItem['currentPage'], 1);
      final lMs = parseReconcileInt(lItem['lastReadAtMs'], 0);
      final rMs = parseReconcileInt(rItem['lastReadAtMs'], 0);
      var chosenPage = max(lPage, rPage);
      if (lMs > 0 || rMs > 0) {
        chosenPage = rMs > lMs ? rPage : (lMs > rMs ? lPage : max(lPage, rPage));
      }
      final next = Map<String, dynamic>.from(lItem);
      next['hasStartedReading'] = lStarted || rStarted || chosenPage > 1;
      next['currentPage'] = chosenPage;
      next['lastReadAtMs'] = max(lMs, rMs);
      mergedById[id] = next;
    }
    await prefs.setString(prefsKey, jsonEncode(mergedById.values.toList()));
  } catch (e) {
    debugPrint('[DataReconciliationService] _mergeKulliyatBookshelfJson notice: $e');
  }
}

/// Ayraç ve vurgulama JSON dizilerini ID bazlı mükerrersiz birleştirir.
Future<void> mergeJsonListById(
  SharedPreferences prefs, {
  required String prefsKey,
  required String remoteRaw,
}) async {
  try {
    final remoteList = jsonDecode(remoteRaw);
    if (remoteList is! List) return;
    final localRaw = prefs.getString(prefsKey) ?? '';
    if (localRaw.isEmpty) {
      await prefs.setString(prefsKey, remoteRaw);
      return;
    }
    final localList = jsonDecode(localRaw);
    if (localList is! List) {
      await prefs.setString(prefsKey, remoteRaw);
      return;
    }

    final mapById = <String, Map<String, dynamic>>{};
    for (final item in localList) {
      if (item is Map<String, dynamic>) {
        final key = (item['id'] ?? '${item['bookId']}_${item['pageNumber']}').toString();
        mapById[key] = item;
      }
    }
    for (final item in remoteList) {
      if (item is Map<String, dynamic>) {
        final key = (item['id'] ?? '${item['bookId']}_${item['pageNumber']}').toString();
        mapById.putIfAbsent(key, () => item);
      }
    }
    await prefs.setString(prefsKey, jsonEncode(mapById.values.toList()));
  } catch (e) {
    debugPrint('[DataReconciliationService] _mergeJsonListById notice: $e');
  }
}
