import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_palette.dart';
import '../lobby/presentation/screens/home_lobby_screen.dart';
import '../onboarding/presentation/screens/welcome_onboarding_screen.dart';
import '../progress/state/auto_cloud_sync_gate.dart';
import '../progress/state/progress_controller.dart';
import '../stats/presentation/screens/stats_screen.dart';

final navigationIndexProvider = StateProvider<int>((ref) => 0);

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasSeenOnboarding = ref.watch(
      progressControllerProvider.select((s) => s.progress.hasSeenOnboarding),
    );
    if (!hasSeenOnboarding) {
      return const WelcomeOnboardingScreen();
    }

    final index = ref.watch(navigationIndexProvider).clamp(0, 1);
    final palette = context.palette;

    return AutoCloudSyncGate(
      child: Scaffold(
        body: IndexedStack(
          index: index,
          children: const [
            HomeLobbyScreen(),
            StatsScreen(),
          ],
        ),
        bottomNavigationBar: _BottomNavBar(
          selectedIndex: index,
          palette: palette,
          onSelect: (next) =>
              ref.read(navigationIndexProvider.notifier).state = next,
        ),
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.selectedIndex,
    required this.palette,
    required this.onSelect,
  });

  final int selectedIndex;
  final AppPalette palette;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border, width: 1.4)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: _NavTabButton(
                  icon: Icons.explore_outlined,
                  selectedIcon: Icons.explore_rounded,
                  label: 'Oyna',
                  selected: selectedIndex == 0,
                  palette: palette,
                  onTap: () => onSelect(0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NavTabButton(
                  icon: Icons.military_tech_outlined,
                  selectedIcon: Icons.military_tech_rounded,
                  label: 'Profil',
                  selected: selectedIndex == 1,
                  palette: palette,
                  onTap: () => onSelect(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          color: selected
              ? palette.arenaGold.withValues(alpha: 0.28)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? palette.inkOutline : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? selectedIcon : icon,
              size: 21,
              color: selected ? palette.ink : palette.inkMuted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? palette.ink : palette.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
