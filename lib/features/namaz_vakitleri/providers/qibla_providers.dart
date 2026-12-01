import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/prayer_times_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../../core/session/session_providers.dart';
import '../domain/qibla_math.dart';
import '../domain/qibla_models.dart';
import '../services/qibla_location_service.dart';
import '../services/qibla_sensor_service.dart';
import 'prayer_providers.dart';
import 'qibla_alignment_helper.dart';
import 'qibla_location_helper.dart';

export 'qibla_alignment_helper.dart' show QiblaParams;

/// Kıble sensör sağlayıcısı (DIP: testlerde sahte kaynakla override edilebilir).
final qiblaSensorSourceProvider =
    Provider.autoDispose<QiblaSensorSource>((ref) {
  final source = DeviceQiblaSensorSource();
  ref.onDispose(source.dispose);
  return source;
});

/// Kıble anlık konum sağlayıcısı (DIP: testlerde sahte kaynakla override edilebilir).
final qiblaLocationSourceProvider =
    Provider.autoDispose<QiblaLocationService>((ref) {
  return NativeQiblaLocationService();
});

class QiblaController extends StateNotifier<QiblaState> {
  final QiblaSensorSource _sensorSource;
  final QiblaLocationService? _locationService;
  final bool _hasExplicitCoordinates;
  String _prayerCityName;

  StreamSubscription<QiblaSensorSample>? _sensorSub;
  Timer? _sensorTimeoutTimer;
  Timer? _lockDwellTimer;
  Timer? _takbirCompleteTimer;
  Timer? _solarRefreshTimer;

  bool _disposed = false;
  bool _hasSensorSample = false;
  bool _userForcedPreview = false;
  bool _figureModeOverridden = false;
  bool _soundOverridden = false;
  bool _isResolvingLocation = false;
  bool _prayerCitySuggestionDismissed = false;
  DateTime _lastDetentHapticAt = DateTime.fromMillisecondsSinceEpoch(0);

  QiblaController({
    required QiblaSensorSource sensorSource,
    QiblaLocationService? locationSource,
    bool hasExplicitCoordinates = false,
    String? prayerCityName,
    required String cityName,
    required double latitude,
    required double longitude,
    required QiblaFigureMode initialFigureMode,
  })  : _sensorSource = sensorSource,
        _locationService = locationSource,
        _hasExplicitCoordinates = hasExplicitCoordinates,
        _prayerCityName = prayerCityName ?? cityName,
        super(
          QiblaLocationHelper.buildInitialState(
            cityName: cityName,
            latitude: latitude,
            longitude: longitude,
            initialFigureMode: initialFigureMode,
            hasExplicitCoordinates: hasExplicitCoordinates,
            hasLocationSource: locationSource != null,
          ),
        ) {
    _initialize();
  }

  void _initialize() {
    unawaited(_loadPreferences());
    if (!_hasExplicitCoordinates && _locationService != null) {
      unawaited(refreshGpsLocation(requestPermission: true));
    }

    _sensorSub = _sensorSource.sampleStream.listen(
      onSensorSample,
      onError: (Object err) {
        debugPrint('[QiblaController] Sensor stream error: $err');
        if (!_disposed && !_hasSensorSample) {
          _activateInteractivePreview(status: QiblaSensorStatus.unavailable);
        }
      },
    );
    _sensorSource.start();

    _sensorTimeoutTimer = Timer(const Duration(milliseconds: 1800), () {
      if (!_disposed && !_hasSensorSample) {
        _activateInteractivePreview(
          status: QiblaSensorStatus.interactivePreview,
        );
      }
    });

    _solarRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_disposed) return;
      final solar = QiblaMath.calculateSolarPosition(
        state.latitude,
        state.longitude,
        DateTime.now().toUtc(),
      );
      state = state.copyWith(
        sunAzimuthDeg: solar.azimuthDeg,
        sunElevationDeg: solar.elevationDeg,
      );
    });
  }

  Future<void> _loadPreferences() async {
    final loaded = await QiblaAlignmentHelper.loadPreferences();
    if (_disposed) return;
    state = state.copyWith(
      figureMode: _figureModeOverridden ? null : loaded.mode,
      isSoundEnabled: _soundOverridden ? null : loaded.sound,
    );
  }

  void _activateInteractivePreview({required QiblaSensorStatus status}) {
    if (_disposed) return;
    state = state.copyWith(
      sensorStatus: status,
      isInteractivePreview: true,
      tiltDeg: 0.0,
      pitchDeg: 0.0,
      rollDeg: 0.0,
    );
    _reevaluateCurrentAlignment(sensorStatus: status, isInteractive: true);
  }

  /// Sensörden gelen yeni eğim düzeltmeli manyetik yön ölçümünü işler.
  void onSensorSample(QiblaSensorSample sample) {
    if (_disposed || _userForcedPreview) return;
    final isFirstSample = !_hasSensorSample;
    if (isFirstSample) {
      _hasSensorSample = true;
      _sensorTimeoutTimer?.cancel();
      _sensorTimeoutTimer = null;
    }

    final nextHeading = QiblaAlignmentHelper.computeSmoothedHeading(
      state: state,
      sample: sample,
      isFirstSample: isFirstSample,
    );
    _evaluateAlignment(
      newHeadingDeg: nextHeading,
      tiltDeg: sample.tiltDeg,
      pitchDeg: sample.pitchDeg,
      rollDeg: sample.rollDeg,
      magneticFieldUt: sample.magneticFieldUt,
      sensorStatus: QiblaAlignmentHelper.resolveSensorStatus(sample),
      isInteractive: false,
      isUsingTrueNorth: sample.isTrueNorth,
    );
  }

  /// Cihaz GPS konumunu tek seferlik yeniler; başarılıysa kıble açısını günceller.
  Future<void> refreshGpsLocation({bool requestPermission = true}) async {
    if (_disposed ||
        _hasExplicitCoordinates ||
        _locationService == null ||
        _isResolvingLocation) {
      return;
    }

    _isResolvingLocation = true;
    if (state.locationSource == QiblaLocationSource.fallbackCity &&
        state.locationStatus != QiblaLocationStatus.resolving) {
      state = state.copyWith(locationStatus: QiblaLocationStatus.resolving);
    }

    try {
      final result = await _locationService.getCurrentLocation(
        requestPermission: requestPermission,
      );
      if (_disposed) return;

      if (result.hasCoordinates) {
        state = QiblaLocationHelper.buildGpsUpdatedState(
          current: state,
          result: result,
          prayerCityName: _prayerCityName,
          prayerCitySuggestionDismissed: _prayerCitySuggestionDismissed,
        );
        _reevaluateCurrentAlignment();
      } else if (state.locationSource == QiblaLocationSource.fallbackCity) {
        state = state.copyWith(
          locationStatus: result.status,
          clearGpsAccuracy: true,
        );
      }
    } catch (e) {
      debugPrint('[QiblaController] GPS location warning: $e');
      if (!_disposed &&
          state.locationSource == QiblaLocationSource.fallbackCity) {
        state = state.copyWith(
          locationStatus: QiblaLocationStatus.unavailable,
          clearGpsAccuracy: true,
        );
      }
    } finally {
      _isResolvingLocation = false;
    }
  }

  Future<bool> openLocationSettings() async {
    if (_disposed || _locationService == null) return false;
    return _locationService.openLocationSettings();
  }

  void dismissPrayerCitySuggestion() {
    _prayerCitySuggestionDismissed = true;
    if (!_disposed && state.suggestedPrayerCity != null) {
      state = state.copyWith(clearSuggestedPrayerCity: true);
    }
  }

  /// Namaz vakitleri şehri değiştiğinde GPS aktifse kıbleyi bozmaz; yalnızca fallback ise günceller.
  void syncFallbackCity({
    required String cityName,
    required double latitude,
    required double longitude,
  }) {
    if (_disposed || _hasExplicitCoordinates) return;
    _prayerCityName = cityName;

    if (state.locationSource == QiblaLocationSource.gps) {
      if (state.suggestedPrayerCity == cityName) {
        state = state.copyWith(clearSuggestedPrayerCity: true);
      }
      return;
    }

    state = QiblaLocationHelper.buildFallbackCityState(
      current: state,
      cityName: cityName,
      latitude: latitude,
      longitude: longitude,
    );
    _reevaluateCurrentAlignment();
  }

  void rotateManualBy(double deltaDeg) {
    if (!_disposed) setManualHeading(state.headingDeg + deltaDeg);
  }

  void setManualHeading(double deg) {
    if (_disposed) return;
    _evaluateAlignment(
      newHeadingDeg: QiblaMath.normalizeAngleDeg(deg),
      tiltDeg: 0.0,
      pitchDeg: 0.0,
      rollDeg: 0.0,
      magneticFieldUt: state.magneticFieldUt,
      sensorStatus: state.sensorStatus == QiblaSensorStatus.unavailable
          ? QiblaSensorStatus.unavailable
          : QiblaSensorStatus.interactivePreview,
      isInteractive: true,
    );
  }

  void _reevaluateCurrentAlignment({
    QiblaSensorStatus? sensorStatus,
    bool? isInteractive,
  }) {
    _evaluateAlignment(
      newHeadingDeg: state.headingDeg,
      tiltDeg: state.tiltDeg,
      pitchDeg: state.pitchDeg,
      rollDeg: state.rollDeg,
      magneticFieldUt: state.magneticFieldUt,
      sensorStatus: sensorStatus ?? state.sensorStatus,
      isInteractive: isInteractive ?? state.isInteractivePreview,
    );
  }

  void _evaluateAlignment({
    required double newHeadingDeg,
    required double tiltDeg,
    required double pitchDeg,
    required double rollDeg,
    required double magneticFieldUt,
    required QiblaSensorStatus sensorStatus,
    required bool isInteractive,
    bool? isUsingTrueNorth,
  }) {
    final prevAbsDelta = state.angleDeltaDeg.abs();
    final newDelta =
        QiblaMath.shortestAngleDelta(newHeadingDeg, state.qiblaBearingDeg);
    final decision = QiblaAlignmentHelper.evaluatePhase(
      currentPhase: state.phase,
      prevAbsDelta: prevAbsDelta,
      newAbsDelta: newDelta.abs(),
      tiltDeg: tiltDeg,
      isInteractive: isInteractive,
      lastDetentHapticAt: _lastDetentHapticAt,
      onDetentHaptic: (ts) => _lastDetentHapticAt = ts,
    );

    if (decision.cancelTimers) _cancelAlignmentTimers();
    if (decision.startLockDwell) _startLockDwellTimer();

    state = state.copyWith(
      headingDeg: newHeadingDeg,
      angleDeltaDeg: newDelta,
      tiltDeg: tiltDeg,
      pitchDeg: pitchDeg,
      rollDeg: rollDeg,
      magneticFieldUt: magneticFieldUt,
      sensorStatus: sensorStatus,
      phase: decision.nextPhase,
      isInteractivePreview: isInteractive,
      isUsingTrueNorth: isUsingTrueNorth,
    );
  }

  void _startLockDwellTimer() {
    _lockDwellTimer?.cancel();
    _lockDwellTimer = Timer(const Duration(milliseconds: 350), () {
      if (!_disposed && state.phase == QiblaAlignmentPhase.locked) {
        _beginTakbirSequence();
      }
    });
  }

  void replayTakbir() {
    if (_disposed || state.phase != QiblaAlignmentPhase.qiyam) return;
    _beginTakbirSequence(incrementReplayTick: true);
  }

  void _beginTakbirSequence({bool incrementReplayTick = false}) {
    state = state.copyWith(
      phase: QiblaAlignmentPhase.takbir,
      takbirReplayTick: incrementReplayTick
          ? state.takbirReplayTick + 1
          : state.takbirReplayTick,
    );
    HapticService.targetReached();
    if (state.isSoundEnabled) unawaited(_playAlignmentAudio());

    _takbirCompleteTimer?.cancel();
    _takbirCompleteTimer = Timer(const Duration(milliseconds: 1350), () {
      if (!_disposed && state.phase == QiblaAlignmentPhase.takbir) {
        state = state.copyWith(phase: QiblaAlignmentPhase.qiyam);
      }
    });
  }

  Future<void> _playAlignmentAudio() async {
    try {
      await SoundPoolService.playChirp(type: 'kumru');
    } catch (e) {
      debugPrint('[QiblaController] Alignment audio warning: $e');
    }
  }

  void _cancelAlignmentTimers() {
    _lockDwellTimer?.cancel();
    _lockDwellTimer = null;
    _takbirCompleteTimer?.cancel();
    _takbirCompleteTimer = null;
  }

  void cycleFigureMode() {
    const order = QiblaFigureMode.values;
    setFigureMode(order[(order.indexOf(state.figureMode) + 1) % order.length]);
  }

  void setFigureMode(QiblaFigureMode mode) {
    if (_disposed) return;
    _figureModeOverridden = true;
    HapticService.selectionClick();
    state = state.copyWith(figureMode: mode);
    unawaited(
      QiblaAlignmentHelper.saveString(
        QiblaAlignmentHelper.prefFigureModeKey,
        mode.name,
      ),
    );
  }

  void toggleSound() {
    if (_disposed) return;
    _soundOverridden = true;
    final nextValue = !state.isSoundEnabled;
    HapticService.selectionClick();
    state = state.copyWith(isSoundEnabled: nextValue);
    unawaited(
      QiblaAlignmentHelper.saveBool(
        QiblaAlignmentHelper.prefSoundEnabledKey,
        nextValue,
      ),
    );
  }

  void toggleInteractivePreview() {
    if (_disposed) return;
    HapticService.selectionClick();
    if (!state.isInteractivePreview) {
      _userForcedPreview = true;
      _activateInteractivePreview(status: QiblaSensorStatus.interactivePreview);
      return;
    }

    _userForcedPreview = false;
    state = state.copyWith(
      isInteractivePreview: false,
      sensorStatus: QiblaSensorStatus.active,
    );
    if (!_hasSensorSample) {
      _sensorTimeoutTimer?.cancel();
      _sensorTimeoutTimer = Timer(const Duration(milliseconds: 1200), () {
        if (!_disposed && !_hasSensorSample) {
          _activateInteractivePreview(
            status: QiblaSensorStatus.interactivePreview,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sensorSub?.cancel();
    _sensorSub = null;
    _sensorTimeoutTimer?.cancel();
    _sensorTimeoutTimer = null;
    _solarRefreshTimer?.cancel();
    _solarRefreshTimer = null;
    _cancelAlignmentTimers();
    super.dispose();
  }
}

final qiblaControllerProvider = StateNotifierProvider.autoDispose
    .family<QiblaController, QiblaState, QiblaParams>((ref, params) {
  final sensorSource = ref.watch(qiblaSensorSourceProvider);
  final locationSource = ref.watch(qiblaLocationSourceProvider);
  final selectedCity = ref.read(selectedCityProvider);
  final avatar = ref.watch(activeSessionProvider.select((s) => s.avatar));

  final coords = PrayerTimesService.cityCoordinates[selectedCity] ??
      PrayerTimesService.cityCoordinates['İstanbul'] ??
      (41.0082, 28.9784);
  final hasExplicitCoords = params.userLat != null && params.userLng != null;

  final controller = QiblaController(
    sensorSource: sensorSource,
    locationSource: hasExplicitCoords ? null : locationSource,
    hasExplicitCoordinates: hasExplicitCoords,
    prayerCityName: selectedCity,
    cityName: selectedCity,
    latitude: params.userLat ?? coords.$1,
    longitude: params.userLng ?? coords.$2,
    initialFigureMode: avatar.toLowerCase().contains('female')
        ? QiblaFigureMode.female
        : QiblaFigureMode.male,
  );

  ref.listen<String>(selectedCityProvider, (_, nextCity) {
    final nextCoords = PrayerTimesService.cityCoordinates[nextCity];
    if (nextCoords != null) {
      controller.syncFallbackCity(
        cityName: nextCity,
        latitude: nextCoords.$1,
        longitude: nextCoords.$2,
      );
    }
  });

  return controller;
});
