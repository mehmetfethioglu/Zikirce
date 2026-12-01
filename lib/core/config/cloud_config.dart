import 'package:flutter/foundation.dart';

@immutable
class CloudConfig {
  const CloudConfig({
    required this.apiBaseUrl,
    this.googleServerClientId = '',
    this.googleIosClientId = '',
    this.requestTimeout = const Duration(seconds: 6),
    this.manifestCheckCooldown = const Duration(hours: 24),
  });

  static const int bundledCorpusVersion = 4;

  static const CloudConfig production = CloudConfig(
    apiBaseUrl: String.fromEnvironment(
      'CUHELA_API_URL',
      defaultValue: 'https://cuhela-api.kilerce.workers.dev',
    ),
    googleServerClientId: String.fromEnvironment(
      'GOOGLE_SERVER_CLIENT_ID',
      defaultValue:
          '896895765486-aq5hn2hcocc8k80i7pacpa3svihthfa1.apps.googleusercontent.com',
    ),
    googleIosClientId: String.fromEnvironment(
      'GOOGLE_IOS_CLIENT_ID',
      defaultValue:
          '896895765486-2nni4tg6jaoqk2p4fmamnni5hi4tld2f.apps.googleusercontent.com',
    ),
  );

  static const CloudConfig offline = CloudConfig(apiBaseUrl: '');

  final String apiBaseUrl;
  final String googleServerClientId;
  final String googleIosClientId;
  final Duration requestTimeout;
  final Duration manifestCheckCooldown;

  int get bundledVersion => bundledCorpusVersion;
  bool get isEnabled => apiBaseUrl.trim().isNotEmpty;

  bool get isGoogleSignInConfigured {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return googleIosClientId.trim().isNotEmpty ||
          googleServerClientId.trim().isNotEmpty;
    }
    return googleServerClientId.trim().isNotEmpty;
  }
}
