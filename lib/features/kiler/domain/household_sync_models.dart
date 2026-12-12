import 'kiler_core_models.dart';

/// Represents a member belonging to a shared Kilerce household.
class HouseholdMember {
  final String userId;
  final String displayName;
  final String role;
  final int joinedAt;

  const HouseholdMember({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.joinedAt,
  });

  factory HouseholdMember.fromJson(Map<String, dynamic> json) {
    return HouseholdMember(
      userId: (json['app_user_id'] as String?) ?? '',
      displayName: (json['display_name'] as String?) ?? 'Ev Üyesi',
      role: (json['role'] as String?) ?? 'member',
      joinedAt: (json['joined_at'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'app_user_id': userId,
        'display_name': displayName,
        'role': role,
        'joined_at': joinedAt,
      };
}

/// Tombstone entry preserving deletions across household syncs.
class HouseholdDeletedTag {
  final String normalizedTag;
  final int deletedAt;

  const HouseholdDeletedTag({
    required this.normalizedTag,
    required this.deletedAt,
  });

  factory HouseholdDeletedTag.fromJson(Map<String, dynamic> json) {
    return HouseholdDeletedTag(
      normalizedTag: (json['normalized_tag'] as String?) ?? '',
      deletedAt: (json['deleted_at'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'normalized_tag': normalizedTag,
        'deleted_at': deletedAt,
      };
}

/// Complete serializable snapshot of shared pantry & shopping list items.
class HouseholdSyncPayload {
  final List<PantryItem> pantryItems;
  final List<ShoppingListItem> shoppingItems;
  final List<HouseholdDeletedTag> deletedPantryTags;
  final List<HouseholdDeletedTag> deletedShoppingTags;

  const HouseholdSyncPayload({
    this.pantryItems = const [],
    this.shoppingItems = const [],
    this.deletedPantryTags = const [],
    this.deletedShoppingTags = const [],
  });

  Map<String, dynamic> toJson() => {
        'pantry': pantryItems
            .map((item) => {
                  ...item.toMap()..remove('id'),
                  'updated_at': item.addedAt,
                })
            .toList(),
        'shopping': shoppingItems
            .map((item) => {
                  ...item.toMap()..remove('id'),
                  'updated_at': item.addedAt,
                })
            .toList(),
        'deletedPantryTags': deletedPantryTags.map((e) => e.toJson()).toList(),
        'deletedShoppingTags': deletedShoppingTags.map((e) => e.toJson()).toList(),
      };

  factory HouseholdSyncPayload.fromJson(Map<String, dynamic> json) {
    final rawPantry = json['pantry'] as List<dynamic>? ?? const [];
    final rawShopping = json['shopping'] as List<dynamic>? ?? const [];
    final rawDelPantry = json['deletedPantryTags'] as List<dynamic>? ?? const [];
    final rawDelShopping = json['deletedShoppingTags'] as List<dynamic>? ?? const [];

    return HouseholdSyncPayload(
      pantryItems: rawPantry
          .whereType<Map<String, dynamic>>()
          .map(PantryItem.fromMap)
          .toList(),
      shoppingItems: rawShopping
          .whereType<Map<String, dynamic>>()
          .map(ShoppingListItem.fromMap)
          .toList(),
      deletedPantryTags: rawDelPantry
          .whereType<Map<String, dynamic>>()
          .map(HouseholdDeletedTag.fromJson)
          .where((e) => e.normalizedTag.isNotEmpty)
          .toList(),
      deletedShoppingTags: rawDelShopping
          .whereType<Map<String, dynamic>>()
          .map(HouseholdDeletedTag.fromJson)
          .where((e) => e.normalizedTag.isNotEmpty)
          .toList(),
    );
  }
}

/// Persisted metadata for the currently joined shared household.
class HouseholdInfo {
  final String householdId;
  final String inviteCode;
  final String name;
  final int revision;
  final List<HouseholdMember> members;
  final int lastSyncedAt;

  const HouseholdInfo({
    required this.householdId,
    required this.inviteCode,
    required this.name,
    required this.revision,
    this.members = const [],
    this.lastSyncedAt = 0,
  });

  HouseholdInfo copyWith({
    int? revision,
    List<HouseholdMember>? members,
    int? lastSyncedAt,
  }) {
    return HouseholdInfo(
      householdId: householdId,
      inviteCode: inviteCode,
      name: name,
      revision: revision ?? this.revision,
      members: members ?? this.members,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'household_id': householdId,
        'invite_code': inviteCode,
        'name': name,
        'revision': revision,
        'members': members.map((m) => m.toJson()).toList(),
        'last_synced_at': lastSyncedAt,
      };

  factory HouseholdInfo.fromServerPayload(
    Map<String, dynamic> json, {
    int? lastSyncedAt,
  }) {
    final hh = (json['household'] as Map<String, dynamic>?) ?? json;
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    return HouseholdInfo(
      householdId: (hh['household_id'] as String?) ?? '',
      inviteCode: (hh['invite_code'] as String?) ?? '',
      name: (hh['name'] as String?) ?? 'Bizim Mutfak',
      revision: (hh['revision'] as num?)?.toInt() ?? 1,
      members: rawMembers
          .whereType<Map<String, dynamic>>()
          .map(HouseholdMember.fromJson)
          .toList(),
      lastSyncedAt: lastSyncedAt ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory HouseholdInfo.fromPrefsJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    return HouseholdInfo(
      householdId: (json['household_id'] as String?) ?? '',
      inviteCode: (json['invite_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Bizim Mutfak',
      revision: (json['revision'] as num?)?.toInt() ?? 1,
      members: rawMembers
          .whereType<Map<String, dynamic>>()
          .map(HouseholdMember.fromJson)
          .toList(),
      lastSyncedAt: (json['last_synced_at'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Response returned from a household backend operation or sync cycle.
class HouseholdSyncResult {
  final HouseholdInfo info;
  final HouseholdSyncPayload snapshot;
  final int syncedPantryCount;
  final int syncedShoppingCount;
  final String message;

  const HouseholdSyncResult({
    required this.info,
    required this.snapshot,
    required this.syncedPantryCount,
    required this.syncedShoppingCount,
    required this.message,
  });
}

/// Structured exception with user-friendly Turkish message for household sync errors.
class HouseholdSyncException implements Exception {
  final String message;
  final int? statusCode;

  const HouseholdSyncException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
