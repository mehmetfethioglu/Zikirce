import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/core_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/navigation/app_shell.dart';
import 'features/progress/state/progress_controller.dart';

class LugatApp extends ConsumerWidget {
  const LugatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final largeText = ref.watch(
      progressControllerProvider.select((s) => s.progress.largeTextEnabled),
    );

    return MaterialApp(
      title: 'Cühela',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        if (!largeText || child == null) return child ?? const SizedBox.shrink();
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: const TextScaler.linear(1.12)),
          child: child,
        );
      },
      home: const AppShell(),
    );
  }
}
