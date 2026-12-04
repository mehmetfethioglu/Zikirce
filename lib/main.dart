import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/providers/core_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
  );
  final telemetry = container.read(telemetryServiceProvider);

  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    telemetry.recordError(
      details.exception,
      details.stack ?? StackTrace.current,
      context: details.context?.toDescription() ?? 'flutter_error',
    );
    previousFlutterError?.call(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    telemetry.recordError(error, stack, context: 'platform_dispatcher');
    return false;
  };

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const LugatApp(),
    ),
  );
}
