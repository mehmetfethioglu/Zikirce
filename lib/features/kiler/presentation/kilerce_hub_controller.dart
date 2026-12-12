import 'package:flutter/foundation.dart';

/// Lightweight mediator allowing secondary routes to switch tabs in KilerceHubScreen
/// without creating circular widget imports.
class KilerceHubController {
  const KilerceHubController._();

  static ValueChanged<int>? _tabSwitcher;

  static void registerTabSwitcher(ValueChanged<int> switcher) {
    _tabSwitcher = switcher;
  }

  static void clearTabSwitcher(ValueChanged<int> switcher) {
    if (_tabSwitcher == switcher) {
      _tabSwitcher = null;
    }
  }

  static void switchToTab(int index) {
    _tabSwitcher?.call(index);
  }
}
