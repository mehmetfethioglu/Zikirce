import 'package:flutter/foundation.dart';

enum LobbyIslandMode {
  stats,
  notice,
  running,
}

/// Live runner & economy metrics unified inside [LobbyDynamicIsland] so
/// the home screen displays strictly ONE top Dynamic Island capsule.
@immutable
class LobbyRunnerTelemetry {
  const LobbyRunnerTelemetry({
    required this.distanceMeters,
    required this.remainingRunSeconds,
    required this.sessionBonusSeconds,
    required this.maxSessionBonusSeconds,
    required this.isLowTime,
    required this.predatorName,
    required this.nextPredatorName,
    required this.metersToNextPredator,
    required this.warningText,
    required this.isSanctuaryApproaching,
  });

  final int distanceMeters;
  final int remainingRunSeconds;
  final int sessionBonusSeconds;
  final int maxSessionBonusSeconds;
  final bool isLowTime;
  final String predatorName;
  final String nextPredatorName;
  final int metersToNextPredator;
  final String warningText;
  final bool isSanctuaryApproaching;
}

@immutable
class LobbyIslandState {
  const LobbyIslandState._({
    required this.mode,
    this.title = '',
    this.subtitle = '',
  });

  const LobbyIslandState.stats() : this._(mode: LobbyIslandMode.stats);

  const LobbyIslandState.notice({
    required String title,
    String subtitle = '',
  }) : this._(
          mode: LobbyIslandMode.notice,
          title: title,
          subtitle: subtitle,
        );

  final LobbyIslandMode mode;
  final String title;
  final String subtitle;
}
