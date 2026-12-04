import '../models/cloud_models.dart';
import '../models/player_progress.dart';

abstract interface class CloudAccountService {
  bool supportsOAuthProvider(AuthProviderType provider);
  CloudAccountStatus get cachedStatus;
  Future<CloudAccountStatus> fetchAccountStatus();
  Future<CloudAuthResult> linkOrRestoreWithOAuth(
    AuthProviderType provider,
    PlayerProgress localProgress,
  );
  Future<bool> unlinkProvider(AuthProviderType provider);
  Future<RecoveryCodeResult> generateRecoveryCode(PlayerProgress localProgress);
  Future<CloudAuthResult> restoreWithRecoveryCode(String rawCode);
  Future<CloudAccountDeleteResult> deleteAccount();
}

class NoopCloudAccountService implements CloudAccountService {
  const NoopCloudAccountService();

  @override
  bool supportsOAuthProvider(AuthProviderType provider) => false;

  @override
  CloudAccountStatus get cachedStatus => const CloudAccountStatus();

  @override
  Future<CloudAccountStatus> fetchAccountStatus() async =>
      const CloudAccountStatus();

  @override
  Future<CloudAuthResult> linkOrRestoreWithOAuth(
    AuthProviderType provider,
    PlayerProgress localProgress,
  ) async =>
      const CloudAuthResult(
        status: CloudAuthActionStatus.notConfigured,
        message: 'Çevrimdışı modda hesap bağlama kapalı.',
      );

  @override
  Future<bool> unlinkProvider(AuthProviderType provider) async => false;

  @override
  Future<RecoveryCodeResult> generateRecoveryCode(
    PlayerProgress localProgress,
  ) async =>
      const RecoveryCodeResult(
        message: 'Çevrimdışı modda kurtarma kodu üretilemez.',
      );

  @override
  Future<CloudAuthResult> restoreWithRecoveryCode(String rawCode) async =>
      const CloudAuthResult(
        status: CloudAuthActionStatus.error,
        message: 'Çevrimdışı modda kurtarma kodu kullanılamaz.',
      );

  @override
  Future<CloudAccountDeleteResult> deleteAccount() async =>
      const CloudAccountDeleteResult(
        ok: true,
        message: 'Çevrimdışı modda yerel hesap sıfırlandı.',
      );
}
