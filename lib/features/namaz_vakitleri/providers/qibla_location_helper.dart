import '../../../../core/services/prayer_times_service.dart';
import '../domain/qibla_math.dart';
import '../domain/qibla_models.dart';
import '../services/qibla_location_service.dart';

/// Stateless geographical and solar state builders for [QiblaController].
class QiblaLocationHelper {
  QiblaLocationHelper._();

  static QiblaState buildInitialState({
    required String cityName,
    required double latitude,
    required double longitude,
    required QiblaFigureMode initialFigureMode,
    required bool hasExplicitCoordinates,
    required bool hasLocationSource,
  }) {
    final bearing = QiblaMath.calculateQiblaBearing(latitude, longitude);
    final distanceKm = QiblaMath.calculateDistanceToKaabaKm(latitude, longitude);
    final declination = QiblaMath.estimateMagneticDeclination(latitude, longitude);
    final solar = QiblaMath.calculateSolarPosition(
      latitude,
      longitude,
      DateTime.now().toUtc(),
    );
    const initialHeading = 0.0;
    final initialDelta = QiblaMath.shortestAngleDelta(initialHeading, bearing);

    return QiblaState(
      cityName: cityName,
      latitude: latitude,
      longitude: longitude,
      qiblaBearingDeg: bearing,
      distanceKm: distanceKm,
      declinationDeg: declination,
      sunAzimuthDeg: solar.azimuthDeg,
      sunElevationDeg: solar.elevationDeg,
      headingDeg: initialHeading,
      angleDeltaDeg: initialDelta,
      tiltDeg: 0.0,
      pitchDeg: 0.0,
      rollDeg: 0.0,
      magneticFieldUt: 45.0,
      sensorStatus: QiblaSensorStatus.active,
      phase: initialDelta.abs() <= QiblaMath.approachingThresholdDeg
          ? QiblaAlignmentPhase.approaching
          : QiblaAlignmentPhase.searching,
      figureMode: initialFigureMode,
      isSoundEnabled: false,
      isInteractivePreview: false,
      locationSource: hasExplicitCoordinates
          ? QiblaLocationSource.manualParams
          : QiblaLocationSource.fallbackCity,
      locationStatus: hasExplicitCoordinates
          ? QiblaLocationStatus.gpsActive
          : (hasLocationSource
              ? QiblaLocationStatus.resolving
              : QiblaLocationStatus.unavailable),
    );
  }

  static QiblaState buildGpsUpdatedState({
    required QiblaState current,
    required QiblaLocationResult result,
    required String prayerCityName,
    required bool prayerCitySuggestionDismissed,
  }) {
    final lat = result.latitude!;
    final lng = result.longitude!;
    final bearing = QiblaMath.calculateQiblaBearing(lat, lng);
    final distanceKm = QiblaMath.calculateDistanceToKaabaKm(lat, lng);
    final declination = QiblaMath.estimateMagneticDeclination(lat, lng);
    final solar =
        QiblaMath.calculateSolarPosition(lat, lng, DateTime.now().toUtc());
    final newDelta = QiblaMath.shortestAngleDelta(current.headingDeg, bearing);

    final nearest = QiblaMath.findNearestCity(
      lat,
      lng,
      PrayerTimesService.cityCoordinates,
    );
    final displayLabel = nearest?.city ??
        '${lat.toStringAsFixed(2)}°, ${lng.toStringAsFixed(2)}°';

    String? nextSuggestedCity;
    if (!prayerCitySuggestionDismissed &&
        nearest != null &&
        nearest.city != prayerCityName) {
      final prayerCoords = PrayerTimesService.cityCoordinates[prayerCityName];
      if (prayerCoords != null) {
        final mismatchKm = QiblaMath.calculateDistanceKm(
          lat,
          lng,
          prayerCoords.$1,
          prayerCoords.$2,
        );
        if (mismatchKm > 50.0) nextSuggestedCity = nearest.city;
      }
    }

    return current.copyWith(
      cityName: displayLabel,
      latitude: lat,
      longitude: lng,
      qiblaBearingDeg: bearing,
      distanceKm: distanceKm,
      declinationDeg: declination,
      sunAzimuthDeg: solar.azimuthDeg,
      sunElevationDeg: solar.elevationDeg,
      angleDeltaDeg: newDelta,
      locationSource: QiblaLocationSource.gps,
      locationStatus: QiblaLocationStatus.gpsActive,
      gpsAccuracyMeters: result.accuracyMeters,
      clearGpsAccuracy: result.accuracyMeters == null,
      suggestedPrayerCity: nextSuggestedCity,
      clearSuggestedPrayerCity: nextSuggestedCity == null,
    );
  }

  static QiblaState buildFallbackCityState({
    required QiblaState current,
    required String cityName,
    required double latitude,
    required double longitude,
  }) {
    final bearing = QiblaMath.calculateQiblaBearing(latitude, longitude);
    final distanceKm = QiblaMath.calculateDistanceToKaabaKm(latitude, longitude);
    final declination = QiblaMath.estimateMagneticDeclination(latitude, longitude);
    final solar = QiblaMath.calculateSolarPosition(
      latitude,
      longitude,
      DateTime.now().toUtc(),
    );
    final newDelta = QiblaMath.shortestAngleDelta(current.headingDeg, bearing);

    return current.copyWith(
      cityName: cityName,
      latitude: latitude,
      longitude: longitude,
      qiblaBearingDeg: bearing,
      distanceKm: distanceKm,
      declinationDeg: declination,
      sunAzimuthDeg: solar.azimuthDeg,
      sunElevationDeg: solar.elevationDeg,
      angleDeltaDeg: newDelta,
    );
  }
}
