import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'household_sync_gateway.dart';
import 'household_sync_models.dart';
import 'kiler_core_models.dart';
import 'kiler_service.dart';

/// Adapter reading/writing local pantry & shopping list state for household merge.
abstract class HouseholdLocalAdapter {
  HouseholdSyncPayload readLocalSnapshot();
  Future<void> applyMergedSnapshot(HouseholdSyncPayload merged);
}

class KilerServiceLocalAdapter implements HouseholdLocalAdapter {
  const KilerServiceLocalAdapter();

  @override
  HouseholdSyncPayload readLocalSnapshot() {
    final state = KilerService.instance.value;
    return HouseholdSyncPayload(
      pantryItems: state.pantryItems,
      shoppingItems: state.shoppingItems,
    );
  }

  @override
  Future<void> applyMergedSnapshot(HouseholdSyncPayload merged) async {
    final currentState = KilerService.instance.value;
    final localPantryByTag = <String, PantryItem>{
      for (final p in currentState.pantryItems) p.normalizedTag: p,
    };
    final localShoppingTags = <String>{
      for (final s in currentState.shoppingItems) s.normalizedTag,
    };

    for (final remoteItem in merged.pantryItems) {
      final existing = localPantryByTag[remoteItem.normalizedTag];
      if (existing == null || remoteItem.addedAt > existing.addedAt) {
        await KilerService.instance.upsertPantryItem(
          remoteItem.copyWith(id: existing?.id),
        );
      }
    }

    for (final remoteShop in merged.shoppingItems) {
      if (!localShoppingTags.contains(remoteShop.normalizedTag)) {
        await KilerService.instance.addShoppingItem(
          name: remoteShop.name,
          sourceNote: remoteShop.sourceNote.isEmpty
              ? 'Ortak ev listesi'
              : remoteShop.sourceNote,
        );
      }
    }
  }
}

class HouseholdSyncState {
  final HouseholdInfo? household;
  final bool isSyncing;
  final String? statusMessage;
  final bool isError;

  const HouseholdSyncState({
    this.household,
    this.isSyncing = false,
    this.statusMessage,
    this.isError = false,
  });

  bool get isLinked => household != null && household!.householdId.isNotEmpty;

  HouseholdSyncState copyWith({
    HouseholdInfo? household,
    bool clearHousehold = false,
    bool? isSyncing,
    String? statusMessage,
    bool clearMessage = false,
    bool? isError,
  }) {
    return HouseholdSyncState(
      household: clearHousehold ? null : (household ?? this.household),
      isSyncing: isSyncing ?? this.isSyncing,
      statusMessage: clearMessage ? null : (statusMessage ?? this.statusMessage),
      isError: isError ?? this.isError,
    );
  }
}

/// Manages shared household lifecycle, local LWW merging, and preferences persistence.
class HouseholdSyncService extends ValueNotifier<HouseholdSyncState> {
  HouseholdSyncService._() : super(const HouseholdSyncState());
  static final HouseholdSyncService instance = HouseholdSyncService._();

  static const String _prefsKey = 'kilerce_household_info_v1';

  HouseholdLocalAdapter _localAdapter = const KilerServiceLocalAdapter();
  HouseholdSyncGateway? _gatewayOverride;

  HouseholdSyncGateway? get _gateway =>
      _gatewayOverride ?? HouseholdSyncGatewayBridge.current;

  @visibleForTesting
  void configureForTesting({
    HouseholdSyncGateway? gateway,
    HouseholdLocalAdapter? localAdapter,
  }) {
    _gatewayOverride = gateway;
    if (localAdapter != null) _localAdapter = localAdapter;
  }

  @visibleForTesting
  void resetForTesting() {
    _gatewayOverride = null;
    _localAdapter = const KilerServiceLocalAdapter();
    value = const HouseholdSyncState();
  }

  /// Pure deterministic Last-Write-Wins merge of local and remote snapshots.
  static HouseholdSyncPayload mergeSnapshotsLocally(
    HouseholdSyncPayload local,
    HouseholdSyncPayload remote,
  ) {
    final pantryDeletes = <String, int>{};
    for (final d in [...local.deletedPantryTags, ...remote.deletedPantryTags]) {
      final prev = pantryDeletes[d.normalizedTag] ?? -1;
      if (d.deletedAt > prev) pantryDeletes[d.normalizedTag] = d.deletedAt;
    }

    final shopDeletes = <String, int>{};
    for (final d in [...local.deletedShoppingTags, ...remote.deletedShoppingTags]) {
      final prev = shopDeletes[d.normalizedTag] ?? -1;
      if (d.deletedAt > prev) shopDeletes[d.normalizedTag] = d.deletedAt;
    }

    final pantryMap = <String, PantryItem>{};
    for (final p in [...remote.pantryItems, ...local.pantryItems]) {
      final delAt = pantryDeletes[p.normalizedTag];
      if (delAt != null && delAt >= p.addedAt) continue;
      final prev = pantryMap[p.normalizedTag];
      if (prev == null || p.addedAt >= prev.addedAt) {
        pantryMap[p.normalizedTag] = p;
      }
    }

    final shopMap = <String, ShoppingListItem>{};
    for (final s in [...remote.shoppingItems, ...local.shoppingItems]) {
      final delAt = shopDeletes[s.normalizedTag];
      if (delAt != null && delAt >= s.addedAt) continue;
      final prev = shopMap[s.normalizedTag];
      if (prev == null || s.addedAt >= prev.addedAt) {
        shopMap[s.normalizedTag] = s;
      }
    }

    return HouseholdSyncPayload(
      pantryItems: pantryMap.values.toList(),
      shoppingItems: shopMap.values.toList(),
      deletedPantryTags: pantryDeletes.entries
          .map((e) => HouseholdDeletedTag(normalizedTag: e.key, deletedAt: e.value))
          .toList(),
      deletedShoppingTags: shopDeletes.entries
          .map((e) => HouseholdDeletedTag(normalizedTag: e.key, deletedAt: e.value))
          .toList(),
    );
  }

  Future<void> loadSavedHousehold() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final info = HouseholdInfo.fromPrefsJson(decoded);
        if (info.householdId.isNotEmpty) {
          value = value.copyWith(household: info, isError: false);
        }
      }
    } catch (e) {
      debugPrint('HouseholdSyncService.loadSavedHousehold error: $e');
    }
  }

  Future<void> _persistHousehold(HouseholdInfo? info) async {
    final prefs = await SharedPreferences.getInstance();
    if (info == null) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, jsonEncode(info.toJson()));
    }
  }

  Future<HouseholdSyncResult?> createHousehold({
    required String name,
    String displayName = 'Ev Sahibi',
  }) async {
    final gateway = _gateway;
    if (gateway == null) {
      value = value.copyWith(
        isError: true,
        statusMessage: 'Ortak ev sunucusu yapılandırılmamış.',
      );
      return null;
    }

    value = value.copyWith(isSyncing: true, clearMessage: true, isError: false);
    try {
      final localSnap = _localAdapter.readLocalSnapshot();
      final response = await gateway.createHousehold(
        name: name.trim().isEmpty ? 'Bizim Mutfak' : name.trim(),
        displayName: displayName.trim().isEmpty ? 'Ev Sahibi' : displayName.trim(),
        initialSnapshot: localSnap,
      );
      await _persistHousehold(response.info);
      final msg = '${response.info.name} evi kuruldu! Davet kodu: ${response.info.inviteCode}';
      value = HouseholdSyncState(household: response.info, statusMessage: msg);
      return HouseholdSyncResult(
        info: response.info,
        snapshot: response.snapshot,
        syncedPantryCount: response.snapshot.pantryItems.length,
        syncedShoppingCount: response.snapshot.shoppingItems.length,
        message: msg,
      );
    } catch (e) {
      value = value.copyWith(
        isSyncing: false,
        isError: true,
        statusMessage: _friendlyError(e),
      );
      return null;
    }
  }

  Future<HouseholdSyncResult?> joinHousehold({
    required String inviteCode,
    String displayName = 'Ev Üyesi',
  }) async {
    final gateway = _gateway;
    if (gateway == null) {
      value = value.copyWith(
        isError: true,
        statusMessage: 'Ortak ev sunucusu yapılandırılmamış.',
      );
      return null;
    }

    final cleanCode = inviteCode.trim().toUpperCase();
    if (cleanCode.length < 4) {
      value = value.copyWith(
        isError: true,
        statusMessage: 'Lütfen geçerli bir davet kodu girin.',
      );
      return null;
    }

    value = value.copyWith(isSyncing: true, clearMessage: true, isError: false);
    try {
      final joined = await gateway.joinHousehold(
        inviteCode: cleanCode,
        displayName: displayName.trim().isEmpty ? 'Ev Üyesi' : displayName.trim(),
      );
      final localSnap = _localAdapter.readLocalSnapshot();
      final mergedLocal = mergeSnapshotsLocally(localSnap, joined.snapshot);
      await _localAdapter.applyMergedSnapshot(mergedLocal);

      final synced = await gateway.syncSnapshot(
        householdId: joined.info.householdId,
        localSnapshot: mergedLocal,
      );
      await _persistHousehold(synced.info);
      final msg = '${synced.info.name} evine katıldın! Dolap ve listeler eşitlendi.';
      value = HouseholdSyncState(household: synced.info, statusMessage: msg);
      return HouseholdSyncResult(
        info: synced.info,
        snapshot: synced.snapshot,
        syncedPantryCount: synced.snapshot.pantryItems.length,
        syncedShoppingCount: synced.snapshot.shoppingItems.length,
        message: msg,
      );
    } catch (e) {
      value = value.copyWith(
        isSyncing: false,
        isError: true,
        statusMessage: _friendlyError(e),
      );
      return null;
    }
  }

  Future<HouseholdSyncResult?> syncNow() async {
    final current = value.household;
    final gateway = _gateway;
    if (current == null || gateway == null) return null;

    value = value.copyWith(isSyncing: true, clearMessage: true, isError: false);
    try {
      final localSnap = _localAdapter.readLocalSnapshot();
      final response = await gateway.syncSnapshot(
        householdId: current.householdId,
        localSnapshot: localSnap,
      );
      final merged = mergeSnapshotsLocally(localSnap, response.snapshot);
      await _localAdapter.applyMergedSnapshot(merged);
      await _persistHousehold(response.info);

      final msg =
          '${response.snapshot.pantryItems.length} kiler, ${response.snapshot.shoppingItems.length} alışveriş ürünü eşitlendi.';
      value = HouseholdSyncState(household: response.info, statusMessage: msg);
      return HouseholdSyncResult(
        info: response.info,
        snapshot: response.snapshot,
        syncedPantryCount: response.snapshot.pantryItems.length,
        syncedShoppingCount: response.snapshot.shoppingItems.length,
        message: msg,
      );
    } catch (e) {
      value = value.copyWith(
        isSyncing: false,
        isError: true,
        statusMessage: 'Çevrimdışı veya sunucuya ulaşılamadı: yerel dolabın güvende.',
      );
      return null;
    }
  }

  Future<void> leaveHousehold() async {
    final current = value.household;
    final gateway = _gateway;
    value = value.copyWith(isSyncing: true, clearMessage: true, isError: false);
    try {
      if (current != null && gateway != null) {
        await gateway.leaveHousehold(current.householdId);
      }
    } catch (e) {
      debugPrint('HouseholdSyncService.leaveHousehold remote note: $e');
    } finally {
      await _persistHousehold(null);
      value = const HouseholdSyncState(
        statusMessage: 'Ortak ev bağlantısından ayrıldın. Yerel dolap verilerin korundu.',
      );
    }
  }

  String _friendlyError(Object err) {
    if (err is HouseholdSyncException) return err.message;
    return 'Ortak ev bağlantısı şu an kurulamadı. Yerel verilerin güvende.';
  }
}
