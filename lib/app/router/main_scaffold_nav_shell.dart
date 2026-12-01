import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/layout/foldable_layout_info.dart';
import '../../core/layout/foldable_two_pane.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/providers/tv_mode_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../features/tv/presentation/screens/zikirce_tv_hub_screen.dart';
import '../../features/zikir/providers/zikir_providers.dart';
import 'main_nav_bar_widgets.dart';

/// Root navigation shell adapting between floating bottom nav and foldable rail.
class MainScaffoldWithNavBar extends ConsumerWidget {
  final Widget child;
  final GoRouterState state;
  final GlobalKey<NavigatorState>? shellNavigatorKey;

  const MainScaffoldWithNavBar({
    super.key,
    required this.child,
    required this.state,
    this.shellNavigatorKey,
  });

  int _calculateSelectedIndex() {
    final location = state.uri.path;
    if (location.startsWith('/irfan')) return 2;
    if (location.startsWith('/zikir')) return 1;
    if (location.startsWith('/namaz')) return 3;
    if (location.startsWith('/kuran')) return 4;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    final shellNav = shellNavigatorKey?.currentState;
    if (shellNav != null && shellNav.canPop()) {
      shellNav.popUntil((route) => route.isFirst);
    }
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/zikir');
      case 2:
        context.go('/irfan');
      case 3:
        context.go('/namaz');
      case 4:
        context.go('/kuran');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isTvModeProvider)) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A1410),
        body: ZikirceTvHubScreen(),
      );
    }

    final colors = context.colors;
    final path = state.uri.path;
    final hideNavBar = ref.watch(isZikirFocusModeProvider) ||
        path.startsWith('/settings') ||
        path.startsWith('/privacy') ||
        path.startsWith('/mushaf') ||
        path.startsWith('/ezber');

    final layout = FoldableLayoutInfo.of(context);
    final selectedIndex = _calculateSelectedIndex();
    final destinations = createNavDestinations(context.l10n.isTurkish);

    if (layout.useNavigationRail && !hideNavBar) {
      return _RailShellScaffold(
        layout: layout,
        colors: colors,
        destinations: destinations,
        selectedIndex: selectedIndex,
        onSelect: (i) => _onItemTapped(i, context),
        child: child,
      );
    }

    if (hideNavBar && layout.useNavigationRail) {
      return Scaffold(
        backgroundColor: colors.pageBackground,
        body: FoldableViewportScope(windowOriginOffset: Offset.zero, child: child),
      );
    }

    return Scaffold(
      extendBody: true,
      backgroundColor: colors.pageBackground,
      body: FoldableViewportScope(
        windowOriginOffset: Offset.zero,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: child,
          ),
        ),
      ),
      bottomNavigationBar: hideNavBar
          ? null
          : _FloatingBottomNavBar(
              destinations: destinations,
              selectedIndex: selectedIndex,
              navHorizontalMargin: layout.isNarrowCoverScreen ? 8.0 : 14.0,
              colors: colors,
              isDark: colors.statusBrightness == Brightness.light,
              onSelect: (i) => _onItemTapped(i, context),
            ),
    );
  }
}

class _RailShellScaffold extends StatelessWidget {
  final FoldableLayoutInfo layout;
  final AppThemeColors colors;
  final List<NavDestinationData> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Widget child;

  const _RailShellScaffold({
    required this.layout,
    required this.colors,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final mediaPadding = MediaQuery.paddingOf(context);
    final railWidth = layout.useExtendedNavigationRail ? 184.0 : 76.0;
    final railTotalWidth = mediaPadding.left + 16.0 + railWidth;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: Row(
        textDirection: TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveFoldableNavRail(
            destinations: destinations,
            selectedIndex: selectedIndex,
            railWidth: railWidth,
            isExtended: layout.useExtendedNavigationRail,
            navBg: colors.cardBackground,
            borderStroke: colors.borderStroke,
            activeColor: colors.accent,
            inactiveColor: colors.secondaryTextAlt,
            primaryTextColor: colors.primaryText,
            isDark: colors.statusBrightness == Brightness.light,
            onSelect: onSelect,
          ),
          Expanded(
            child: FoldableViewportScope(
              windowOriginOffset: Offset(railTotalWidth, 0),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingBottomNavBar extends StatelessWidget {
  final List<NavDestinationData> destinations;
  final int selectedIndex;
  final double navHorizontalMargin;
  final AppThemeColors colors;
  final bool isDark;
  final ValueChanged<int> onSelect;

  const _FloatingBottomNavBar({
    required this.destinations,
    required this.selectedIndex,
    required this.navHorizontalMargin,
    required this.colors,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      left: false,
      right: false,
      bottom: true,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            margin: EdgeInsets.only(
              left: navHorizontalMargin,
              right: navHorizontalMargin,
              bottom: 14,
            ),
            height: 68,
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: colors.borderStroke, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                for (int i = 0; i < destinations.length; i++)
                  Expanded(
                    child: BottomNavBarItem(
                      svgPath: destinations[i].svgPath,
                      fallbackIcon: destinations[i].fallbackIcon,
                      tooltip: destinations[i].label,
                      isSelected: selectedIndex == i,
                      activeColor: colors.accent,
                      inactiveColor: colors.secondaryTextAlt,
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
