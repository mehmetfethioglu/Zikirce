import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/haptic_service.dart';
import '../domain/qibla_math.dart';
import '../domain/qibla_models.dart';

/// Kıble ekranı için isteğe bağlı koordinat parametresi.
@immutable
class QiblaParams {
  final double? userLat;
  final double? userLng;

  const QiblaParams({this.userLat, this.userLng});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QiblaParams &&
          runtimeType == other.runtimeType &&
          userLat == other.userLat &&
          userLng == other.userLng;

  @override
  int get hashCode => Object.hash(userLat, userLng);
}

class QiblaAlignmentDecision {
  final QiblaAlignmentPhase nextPhase;
  final bool cancelTimers;
  final bool startLockDwell;

  const QiblaAlignmentDecision({
    required this.nextPhase,
    this.cancelTimers = false,
    this.startLockDwell = false,
  });
}

/// Heading smoothing, alignment phase transitions, and preference helpers.
class QiblaAlignmentHelper {
  QiblaAlignmentHelper._();

  static const String prefFigureModeKey = 'qibla_figure_mode_v1';
  static const String prefSoundEnabledKey = 'qibla_sound_enabled_v1';
  static const double headingSmoothAlpha = 0.28;
  static const List<double> approachingDetents = <double>[20.0, 12.0, 6.0];

  static double computeSmoothedHeading({
    required QiblaState state,
    required QiblaSensorSample sample,
    required bool isFirstSample,
  }) {
    final trueTargetHeading = sample.isTrueNorth
        ? QiblaMath.normalizeAngleDeg(sample.headingDeg)
        : QiblaMath.normalizeAngleDeg(sample.headingDeg + state.declinationDeg);
    if (isFirstSample || state.isInteractivePreview) return trueTargetHeading;

    final rawDiff =
        QiblaMath.shortestAngleDelta(state.headingDeg, trueTargetHeading).abs();
    final isLockedOrAligned = state.phase == QiblaAlignmentPhase.locked ||
        state.phase == QiblaAlignmentPhase.takbir ||
        state.phase == QiblaAlignmentPhase.qiyam;

    if (isLockedOrAligned && rawDiff < 1.5) return state.headingDeg;

    final double alpha;
    if (isLockedOrAligned) {
      alpha = 0.08;
    } else if (state.angleDeltaDeg.abs() < 12.0) {
      alpha = 0.14;
    } else {
      alpha = headingSmoothAlpha;
    }
    return QiblaMath.smoothAngleDeg(state.headingDeg, trueTargetHeading, alpha);
  }

  static QiblaSensorStatus resolveSensorStatus(QiblaSensorSample sample) {
    final hasMagneticAnomaly = sample.magneticFieldUt > 0 &&
        (sample.magneticFieldUt < QiblaMath.minValidMagneticFieldUt ||
            sample.magneticFieldUt > QiblaMath.maxValidMagneticFieldUt);
    return (sample.needsCalibration || hasMagneticAnomaly)
        ? QiblaSensorStatus.interference
        : QiblaSensorStatus.active;
  }

  static QiblaAlignmentDecision evaluatePhase({
    required QiblaAlignmentPhase currentPhase,
    required double prevAbsDelta,
    required double newAbsDelta,
    required double tiltDeg,
    required bool isInteractive,
    required DateTime lastDetentHapticAt,
    required ValueChanged<DateTime> onDetentHaptic,
  }) {
    final canAlign = isInteractive || tiltDeg <= QiblaMath.maxFlatTiltDeg;
    final canKeepAligned =
        isInteractive || tiltDeg <= QiblaMath.maxLockedTiltDeg;

    if (currentPhase == QiblaAlignmentPhase.takbir ||
        currentPhase == QiblaAlignmentPhase.qiyam) {
      if (!canKeepAligned || newAbsDelta > QiblaMath.alignmentExitDeg) {
        return QiblaAlignmentDecision(
          nextPhase: newAbsDelta <= QiblaMath.approachingThresholdDeg
              ? QiblaAlignmentPhase.approaching
              : QiblaAlignmentPhase.searching,
          cancelTimers: true,
        );
      }
      return QiblaAlignmentDecision(nextPhase: currentPhase);
    }

    if (currentPhase == QiblaAlignmentPhase.locked) {
      if (!canAlign || newAbsDelta > QiblaMath.alignmentEnterDeg) {
        return QiblaAlignmentDecision(
          nextPhase: newAbsDelta <= QiblaMath.approachingThresholdDeg
              ? QiblaAlignmentPhase.approaching
              : QiblaAlignmentPhase.searching,
          cancelTimers: true,
        );
      }
      return const QiblaAlignmentDecision(nextPhase: QiblaAlignmentPhase.locked);
    }

    if (canAlign && newAbsDelta <= QiblaMath.alignmentEnterDeg) {
      return const QiblaAlignmentDecision(
        nextPhase: QiblaAlignmentPhase.locked,
        startLockDwell: true,
      );
    }

    _maybeTriggerDetent(
      canAlign: canAlign,
      prevAbsDelta: prevAbsDelta,
      newAbsDelta: newAbsDelta,
      lastDetentHapticAt: lastDetentHapticAt,
      onDetentHaptic: onDetentHaptic,
    );
    return QiblaAlignmentDecision(
      nextPhase: newAbsDelta <= QiblaMath.approachingThresholdDeg
          ? QiblaAlignmentPhase.approaching
          : QiblaAlignmentPhase.searching,
    );
  }

  static void _maybeTriggerDetent({
    required bool canAlign,
    required double prevAbsDelta,
    required double newAbsDelta,
    required DateTime lastDetentHapticAt,
    required ValueChanged<DateTime> onDetentHaptic,
  }) {
    if (!canAlign || newAbsDelta >= prevAbsDelta) return;
    final now = DateTime.now();
    if (now.difference(lastDetentHapticAt).inMilliseconds < 180) return;

    for (final threshold in approachingDetents) {
      if (prevAbsDelta > threshold && newAbsDelta <= threshold) {
        onDetentHaptic(now);
        HapticService.selectionClick();
        break;
      }
    }
  }

  static Future<({QiblaFigureMode? mode, bool? sound})> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      QiblaFigureMode? savedMode;
      final modeStr = prefs.getString(prefFigureModeKey);
      if (modeStr != null) {
        for (final mode in QiblaFigureMode.values) {
          if (mode.name == modeStr) {
            savedMode = mode;
            break;
          }
        }
      }
      return (mode: savedMode, sound: prefs.getBool(prefSoundEnabledKey));
    } catch (e) {
      debugPrint('[QiblaController] Preferences load warning: $e');
      return (mode: null, sound: null);
    }
  }

  static Future<void> saveString(String key, String value) async {
    try {
      await (await SharedPreferences.getInstance()).setString(key, value);
    } catch (e) {
      debugPrint('[QiblaController] Save pref warning ($key): $e');
    }
  }

  static Future<void> saveBool(String key, bool value) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(key, value);
    } catch (e) {
      debugPrint('[QiblaController] Save bool pref warning ($key): $e');
    }
  }
}
