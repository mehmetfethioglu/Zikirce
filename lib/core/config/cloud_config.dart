import 'package:flutter/foundation.dart';

@immutable
class CloudConfig {
  const CloudConfig({
    required this.apiBaseUrl,
    this.requestTimeout = const Duration(seconds: 6),
    this.manifestCheckCooldown = const Duration(hours: 24),
  });

  static const int bundledCorpusVersion = 4;

  static const CloudConfig production = CloudConfig(
    apiBaseUrl: String.fromEnvironment(
      'CUHELA_API_URL',
      defaultValue: 'https://cuhela-api.kilerce.workers.dev',
    ),
  );

  static const CloudConfig offline = CloudConfig(apiBaseUrl: '');

  final String apiBaseUrl;
  final Duration requestTimeout;
  final Duration manifestCheckCooldown;

  int get bundledVersion => bundledCorpusVersion;
  bool get isEnabled => apiBaseUrl.trim().isNotEmpty;
}
