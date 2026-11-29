import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/app_preferences.dart';
import '../../domain/ocr_precision_profile.dart';

/// Persists the user's selected [OcrPrecisionMode] via [AppPreferences].
class OcrPrecisionPreferences {
  static const String _storageKey = 'tahrir_ocr_precision_mode';

  final AppPreferences _prefs;

  const OcrPrecisionPreferences(this._prefs);

  Future<OcrPrecisionMode> loadMode() async {
    final raw = await _prefs.getString(_storageKey);
    return OcrPrecisionMode.fromStorageKey(raw);
  }

  Future<void> saveMode(OcrPrecisionMode mode) async {
    await _prefs.setString(_storageKey, mode.storageKey);
  }
}

/// Manages active [OcrPrecisionMode] state in Riverpod without leaking
/// presentation/storage dependencies into domain models or OCR services.
class OcrPrecisionNotifier extends StateNotifier<OcrPrecisionMode> {
  final OcrPrecisionPreferences _preferences;
  bool _hasExplicitUpdate = false;

  OcrPrecisionNotifier(this._preferences) : super(OcrPrecisionMode.balanced) {
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final saved = await _preferences.loadMode();
    if (mounted && !_hasExplicitUpdate) {
      state = saved;
    }
  }

  Future<void> setMode(OcrPrecisionMode mode) async {
    _hasExplicitUpdate = true;
    if (state != mode) {
      state = mode;
    }
    await _preferences.saveMode(mode);
  }
}

final ocrPrecisionPreferencesProvider = Provider<OcrPrecisionPreferences>((ref) {
  return OcrPrecisionPreferences(ref.watch(appPreferencesProvider));
});

final ocrPrecisionProvider =
    StateNotifierProvider<OcrPrecisionNotifier, OcrPrecisionMode>((ref) {
  return OcrPrecisionNotifier(ref.watch(ocrPrecisionPreferencesProvider));
});
