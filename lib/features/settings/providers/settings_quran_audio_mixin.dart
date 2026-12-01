import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/audio_download_service.dart';
import 'settings_state.dart';

/// Kur'an/Ezber okuyucu tercihleri, ses indirme kontrolü ve masaüstü kısayol ayarları mixin'i.
mixin SettingsQuranAudioMixin on StateNotifier<SettingsState> {
  Future<void> setSessionPrefString(
    SharedPreferences prefs,
    String key,
    String value, [
    String? customSessionId,
  ]);
  Future<void> setSessionPrefBool(
    SharedPreferences prefs,
    String key,
    bool value, [
    String? customSessionId,
  ]);

  Future<void> setSelectedQuranTheme(String theme) async {
    state = state.copyWith(selectedQuranTheme: theme);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedQuranTheme', theme);
  }

  Future<void> setSelectedEzberTheme(String theme) async {
    state = state.copyWith(selectedEzberTheme: theme);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedEzberTheme', theme);
  }

  Future<void> toggleBoldArabic(bool val) async {
    state = state.copyWith(isBoldArabic: val);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsBoldArabic', val);
  }

  Future<void> toggleMaskingMode(bool val) async {
    state = state.copyWith(isMaskingMode: val);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsMaskingMode', val);
  }

  Future<void> toggleBlurMode(bool val) async {
    state = state.copyWith(isBlurMode: val);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsBlurMode', val);
  }

  Future<void> togglePlayBesmeleOnStart(bool val) async {
    state = state.copyWith(isPlayBesmeleOnStartEnabled: val);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsPlayBesmeleOnStartEnabled', val);
  }

  Future<void> setWordTrackingMode(String mode) async {
    state = state.copyWith(wordTrackingMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'WordTrackingMode', mode);
  }

  Future<void> refreshAudioStorageInfo() async {
    final count = await AudioDownloadService.getDownloadedAudioCount();
    final sizeMb = await AudioDownloadService.getTotalStorageSizeMb();
    if (!mounted) return;
    state = state.copyWith(
      downloadedAudioCount: count,
      audioStorageSizeMb: sizeMb,
    );
  }

  Future<void> startAudioDownload() async {
    final service = AudioDownloadService();
    if (!mounted) return;
    state = state.copyWith(
      isAudioDownloading: true,
      isAudioDownloadPaused: false,
      audioDownloadProgress: 0.0,
      audioDownloadStatus: 'Ses dosyaları hazırlanıyor...',
    );

    await service.downloadAllQuran(
      onProgress: (p) {
        if (!mounted) return;
        state = state.copyWith(
          isAudioDownloading: p.isDownloading,
          isAudioDownloadPaused: p.isPaused,
          audioDownloadProgress: p.progress,
          audioDownloadStatus: p.statusText,
          downloadedAudioCount: p.completed,
        );
      },
    );

    if (!mounted) return;
    await refreshAudioStorageInfo();
    if (!mounted) return;
    final actualCount = state.downloadedAudioCount;
    state = state.copyWith(
      isAudioDownloading: false,
      isAudioDownloadPaused: false,
      audioDownloadProgress: actualCount >= 6236 ? 1.0 : (actualCount / 6236),
      audioDownloadStatus: actualCount >= 6236
          ? 'Tüm ses dosyaları başarıyla indirildi.'
          : '$actualCount / 6236 ayet indirildi.',
    );
  }

  void cancelAudioDownload() {
    AudioDownloadService().cancelDownload();
    if (!mounted) return;
    state = state.copyWith(
      isAudioDownloading: false,
      isAudioDownloadPaused: false,
      audioDownloadStatus: 'İndirme iptal edildi.',
    );
    refreshAudioStorageInfo();
  }

  void toggleAudioDownloadPause() {
    AudioDownloadService().togglePause();
    if (!mounted) return;
    state = state.copyWith(
      isAudioDownloadPaused: AudioDownloadService().isPaused,
    );
  }

  Future<void> downloadJuz(int juzNumber) async {
    final service = AudioDownloadService();
    if (!mounted) return;
    state = state.copyWith(
      isAudioDownloading: true,
      isAudioDownloadPaused: false,
      audioDownloadProgress: 0.0,
      audioDownloadStatus: '$juzNumber. Cüz hazırlanıyor...',
    );

    await service.downloadJuz(
      juzNumber,
      onProgress: (p) {
        if (!mounted) return;
        state = state.copyWith(
          isAudioDownloading: p.isDownloading,
          isAudioDownloadPaused: p.isPaused,
          audioDownloadProgress: p.progress,
          audioDownloadStatus: '$juzNumber. Cüz: ${p.statusText}',
        );
      },
    );

    if (!mounted) return;
    await refreshAudioStorageInfo();
    if (!mounted) return;
    state = state.copyWith(
      isAudioDownloading: false,
      isAudioDownloadPaused: false,
      audioDownloadProgress: 1.0,
      audioDownloadStatus: '$juzNumber. Cüz başarıyla indirildi.',
    );
  }

  Future<void> deleteJuzAudios(int juzNumber) async {
    await AudioDownloadService.deleteJuzAudios(juzNumber);
    if (!mounted) return;
    await refreshAudioStorageInfo();
  }

  Future<void> deleteAllAudios() async {
    await AudioDownloadService.deleteAllAudios();
    if (!mounted) return;
    await refreshAudioStorageInfo();
    if (!mounted) return;
    state = state.copyWith(
      audioDownloadProgress: 0.0,
      audioDownloadStatus: 'Tüm ses dosyaları silindi.',
    );
  }

  Future<void> toggleDesktopMouseWheel() async {
    final next = !state.desktopMouseWheelEnabled;
    state = state.copyWith(desktopMouseWheelEnabled: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('DesktopMouseWheelEnabled', next);
  }

  Future<void> toggleDesktopFullScreenClick() async {
    final next = !state.desktopFullScreenClickEnabled;
    state = state.copyWith(desktopFullScreenClickEnabled: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('DesktopFullScreenClickEnabled', next);
  }

  Future<void> toggleDesktopSpaceKey() async {
    final next = !state.desktopSpaceKeyEnabled;
    state = state.copyWith(desktopSpaceKeyEnabled: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('DesktopSpaceKeyEnabled', next);
  }

  Future<void> toggleDesktopEnterKey() async {
    final next = !state.desktopEnterKeyEnabled;
    state = state.copyWith(desktopEnterKeyEnabled: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('DesktopEnterKeyEnabled', next);
  }

  Future<void> toggleDesktopArrowKeys() async {
    final next = !state.desktopArrowKeysEnabled;
    state = state.copyWith(desktopArrowKeysEnabled: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('DesktopArrowKeysEnabled', next);
  }
}
