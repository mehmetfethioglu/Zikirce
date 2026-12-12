import 'household_sync_models.dart';

/// DIP abstraction for remote shared household synchronization.
abstract class HouseholdSyncGateway {
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> createHousehold({
    required String name,
    required String displayName,
    required HouseholdSyncPayload initialSnapshot,
  });

  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> joinHousehold({
    required String inviteCode,
    required String displayName,
  });

  Future<void> leaveHousehold(String householdId);

  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> fetchState(
    String householdId,
  );

  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> syncSnapshot({
    required String householdId,
    required HouseholdSyncPayload localSnapshot,
  });
}

/// Registry bridge injected during startup in `main.dart` so domain stays independent of data.
class HouseholdSyncGatewayBridge {
  HouseholdSyncGatewayBridge._();

  static HouseholdSyncGateway? _delegate;

  static void register(HouseholdSyncGateway gateway) {
    _delegate = gateway;
  }

  static HouseholdSyncGateway? get current => _delegate;

  static void resetForTesting() {
    _delegate = null;
  }
}
