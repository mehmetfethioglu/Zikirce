import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hafızlık ana ekranında isteğe bağlı detay bloklarının görünürlük tercihleri.
class HifzUiPrefs {
  final bool showFsrsList;
  final bool showRefikOnHome;
  final bool showFreePagePicker;

  const HifzUiPrefs({
    this.showFsrsList = false,
    this.showRefikOnHome = false,
    this.showFreePagePicker = false,
  });

  HifzUiPrefs copyWith({
    bool? showFsrsList,
    bool? showRefikOnHome,
    bool? showFreePagePicker,
  }) {
    return HifzUiPrefs(
      showFsrsList: showFsrsList ?? this.showFsrsList,
      showRefikOnHome: showRefikOnHome ?? this.showRefikOnHome,
      showFreePagePicker: showFreePagePicker ?? this.showFreePagePicker,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HifzUiPrefs &&
        other.showFsrsList == showFsrsList &&
        other.showRefikOnHome == showRefikOnHome &&
        other.showFreePagePicker == showFreePagePicker;
  }

  @override
  int get hashCode => Object.hash(showFsrsList, showRefikOnHome, showFreePagePicker);
}

/// Hafızlık ana ekranı opsiyonel görünüm anahtarlarını SharedPreferences'ta saklar.
class HifzUiPrefsNotifier extends StateNotifier<HifzUiPrefs> {
  static const String keyShowFsrsList = 'hifz_ui_show_fsrs_list';
  static const String keyShowRefikHome = 'hifz_ui_show_refik_home';
  static const String keyShowFreePagePicker = 'hifz_ui_show_free_page_picker';

  HifzUiPrefsNotifier() : super(const HifzUiPrefs()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      state = HifzUiPrefs(
        showFsrsList: prefs.getBool(keyShowFsrsList) ?? false,
        showRefikOnHome: prefs.getBool(keyShowRefikHome) ?? false,
        showFreePagePicker: prefs.getBool(keyShowFreePagePicker) ?? false,
      );
    } catch (e) {
      debugPrint('[HifzUiPrefsNotifier] load error: $e');
    }
  }

  Future<void> setShowFsrsList(bool value) async {
    state = state.copyWith(showFsrsList: value);
    await _persist(keyShowFsrsList, value);
  }

  Future<void> setShowRefikOnHome(bool value) async {
    state = state.copyWith(showRefikOnHome: value);
    await _persist(keyShowRefikHome, value);
  }

  Future<void> setShowFreePagePicker(bool value) async {
    state = state.copyWith(showFreePagePicker: value);
    await _persist(keyShowFreePagePicker, value);
  }

  Future<void> _persist(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (e) {
      debugPrint('[HifzUiPrefsNotifier] persist error: $e');
    }
  }
}

final hifzUiPrefsProvider =
    StateNotifierProvider<HifzUiPrefsNotifier, HifzUiPrefs>((ref) {
  return HifzUiPrefsNotifier();
});
