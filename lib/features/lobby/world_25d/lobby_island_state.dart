import 'package:flutter/foundation.dart';

enum LobbyIslandMode {
  stats,
  notice,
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
