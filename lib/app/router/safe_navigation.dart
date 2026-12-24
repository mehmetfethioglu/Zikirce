import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Returns `true` when [configuration] has a non-empty match tree and every
/// active [ShellRouteMatch] in the chain has a mounted navigator and matches.
bool hasValidGoRouterMatchTree(RouteMatchList configuration) {
  if (configuration.matches.isEmpty) {
    return false;
  }
  RouteMatchBase walker = configuration.matches.last;
  while (walker is ShellRouteMatch) {
    if (walker.navigatorKey.currentState == null || walker.matches.isEmpty) {
      return false;
    }
    walker = walker.matches.last;
  }
  return true;
}

/// Guards [RootBackButtonDispatcher.didPopRoute] against `go_router 14.8.1`'s
/// unguarded `currentConfiguration.matches.last` in `_findCurrentNavigator`.
class SafeRootBackButtonDispatcher extends RootBackButtonDispatcher {
  final GoRouter router;
  final String fallbackLocation;

  SafeRootBackButtonDispatcher({
    required this.router,
    this.fallbackLocation = '/',
  });

  @override
  Future<bool> didPopRoute() async {
    final config = router.routerDelegate.currentConfiguration;
    if (hasValidGoRouterMatchTree(config)) {
      return super.didPopRoute();
    }
    final nav = router.routerDelegate.navigatorKey.currentState;
    if (nav != null && nav.canPop()) {
      return nav.maybePop();
    }
    if (config.matches.isEmpty && nav != null) {
      router.go(fallbackLocation);
      return true;
    }
    return false;
  }
}

/// Pops the current route only if [expectedRoute] (or `ModalRoute.of(context)`)
/// is still current, preventing double-pop of underlying shell routes and
/// falling back to [fallbackLocation] when no poppable route remains.
void safePopOrGo(
  BuildContext context, {
  String fallbackLocation = '/',
  Route<dynamic>? expectedRoute,
  Object? result,
}) {
  if (!context.mounted) return;
  final currentRoute = expectedRoute ?? ModalRoute.of(context);
  if (currentRoute != null && !currentRoute.isCurrent) return;

  final navigator = Navigator.maybeOf(context);
  if (navigator != null && navigator.canPop()) {
    navigator.pop(result);
    return;
  }

  final router = GoRouter.maybeOf(context);
  if (router != null) {
    if (router.canPop()) {
      router.pop(result);
    } else {
      router.go(fallbackLocation);
    }
  }
}
