import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/hifz_local_model_manager.dart';
import '../domain/hifz_local_model_catalog.dart';

final hifzLocalModelManagerProvider = Provider<HifzLocalModelManager>((ref) {
  return HifzLocalModelManager();
});

/// Reactive controller managing installed local AI packs, downloads, and preferences.
class HifzLocalModelStateNotifier extends StateNotifier<HifzLocalModelManagerState> {
  final HifzLocalModelManager _manager;

  HifzLocalModelStateNotifier(this._manager)
      : super(const HifzLocalModelManagerState()) {
    refresh();
  }

  Future<void> refresh() async {
    try {
      final installed = await _manager.getInstalledPackIds();
      final preference = await _manager.loadPreference();
      final advisory = await _manager.isQmlAdvisoryAccepted();
      if (!mounted) return;
      state = state.copyWith(
        installedPackIds: installed,
        preference: preference,
        qmlAdvisoryAccepted: advisory,
        isInitialized: true,
        clearError: true,
      );
    } catch (e) {
      debugPrint('[HifzLocalModelStateNotifier] refresh error: $e');
      if (!mounted) return;
      state = state.copyWith(isInitialized: true, errorMessage: e.toString());
    }
  }

  Future<void> acceptQmlAdvisory() async {
    await _manager.acceptQmlAdvisory();
    if (!mounted) return;
    state = state.copyWith(qmlAdvisoryAccepted: true);
  }

  Future<void> setPreference(HifzEnginePreference preference) async {
    await _manager.setPreference(preference);
    if (!mounted) return;
    state = state.copyWith(preference: preference, clearError: true);
  }

  Future<bool> downloadPack(HifzLocalModelPackId packId) async {
    if (state.isDownloading) return false;
    state = state.copyWith(
      activeDownloadPackId: packId,
      downloadProgress: 0.0,
      downloadStatusText: 'İndirme hazırlanıyor...',
      clearError: true,
    );
    try {
      await _manager.downloadPack(
        packId,
        onProgress: (progress, status) {
          if (!mounted) return;
          state = state.copyWith(
            downloadProgress: progress,
            downloadStatusText: status,
          );
        },
      );
      final installed = await _manager.getInstalledPackIds();
      if (!mounted) return true;
      state = state.copyWith(
        installedPackIds: installed,
        clearActiveDownload: true,
        clearDownloadStatus: true,
        downloadProgress: 1.0,
      );
      return true;
    } on DioException catch (e) {
      if (!mounted) return false;
      final isCancelled = e.type == DioExceptionType.cancel;
      state = state.copyWith(
        clearActiveDownload: true,
        clearDownloadStatus: true,
        downloadProgress: 0.0,
        errorMessage: isCancelled ? 'İndirme iptal edildi.' : 'İndirme hatası: ${e.message}',
      );
      return false;
    } catch (e) {
      debugPrint('[HifzLocalModelStateNotifier] downloadPack error: $e');
      if (!mounted) return false;
      state = state.copyWith(
        clearActiveDownload: true,
        clearDownloadStatus: true,
        downloadProgress: 0.0,
        errorMessage: 'Model doğrulanamadı: $e',
      );
      return false;
    }
  }

  void cancelDownload() {
    _manager.cancelDownload();
  }

  Future<void> deletePack(HifzLocalModelPackId packId) async {
    try {
      await _manager.deletePack(packId);
      final installed = await _manager.getInstalledPackIds();
      var nextPref = state.preference;
      if (state.preference.mappedPackId == packId) {
        nextPref = HifzEnginePreference.auto;
        await _manager.setPreference(nextPref);
      }
      if (!mounted) return;
      state = state.copyWith(
        installedPackIds: installed,
        preference: nextPref,
        clearError: true,
      );
    } catch (e) {
      debugPrint('[HifzLocalModelStateNotifier] deletePack error: $e');
      if (!mounted) return;
      state = state.copyWith(errorMessage: 'Model silinemedi: $e');
    }
  }
}

final hifzLocalModelStateProvider =
    StateNotifierProvider<HifzLocalModelStateNotifier, HifzLocalModelManagerState>(
  (ref) => HifzLocalModelStateNotifier(ref.watch(hifzLocalModelManagerProvider)),
);
