import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../lobby/presentation/screens/home_lobby_screen.dart';
import '../onboarding/presentation/screens/welcome_onboarding_screen.dart';
import '../progress/state/auto_cloud_sync_gate.dart';
import '../progress/state/progress_controller.dart';
import 'deep_link_gate.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasSeenOnboarding = ref.watch(
      progressControllerProvider.select((s) => s.progress.hasSeenOnboarding),
    );
    if (!hasSeenOnboarding) {
      return const DeepLinkGate(child: WelcomeOnboardingScreen());
    }

    return const DeepLinkGate(
      child: AutoCloudSyncGate(
        child: Scaffold(body: HomeLobbyScreen()),
      ),
    );
  }
}
