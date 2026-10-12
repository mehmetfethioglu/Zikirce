import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PomodoroPhase { play, focus }

class PomodoroState {
  final bool isEnabled;
  final PomodoroPhase phase;
  final int playDurationMinutes;
  final int focusDurationMinutes;
  final int remainingSeconds;
  final bool isRunning;
  final int completedFocusCount;

  PomodoroState({
    this.isEnabled = true,
    this.phase = PomodoroPhase.play,
    this.playDurationMinutes = 10,
    this.focusDurationMinutes = 50,
    this.remainingSeconds = 600, // 10 minutes default play
    this.isRunning = false,
    this.completedFocusCount = 0,
  });

  bool get isWordWheelLocked => isEnabled && phase == PomodoroPhase.focus;

  PomodoroState copyWith({
    bool? isEnabled,
    PomodoroPhase? phase,
    int? playDurationMinutes,
    int? focusDurationMinutes,
    int? remainingSeconds,
    bool? isRunning,
    int? completedFocusCount,
  }) {
    return PomodoroState(
      isEnabled: isEnabled ?? this.isEnabled,
      phase: phase ?? this.phase,
      playDurationMinutes: playDurationMinutes ?? this.playDurationMinutes,
      focusDurationMinutes: focusDurationMinutes ?? this.focusDurationMinutes,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      completedFocusCount: completedFocusCount ?? this.completedFocusCount,
    );
  }
}

class PomodoroNotifier extends StateNotifier<PomodoroState> {
  Timer? _timer;

  PomodoroNotifier() : super(PomodoroState());

  void toggleEnabled(bool enabled) {
    state = state.copyWith(isEnabled: enabled);
    if (!enabled) {
      pauseTimer();
    }
  }

  void updateDurations({required int playMinutes, required int focusMinutes}) {
    final newRemaining = state.phase == PomodoroPhase.play
        ? playMinutes * 60
        : focusMinutes * 60;
    state = state.copyWith(
      playDurationMinutes: playMinutes,
      focusDurationMinutes: focusMinutes,
      remainingSeconds: newRemaining,
    );
  }

  void startTimer() {
    if (state.isRunning) return;
    state = state.copyWith(isRunning: true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.remainingSeconds > 0) {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      } else {
        _switchPhase();
      }
    });
  }

  void pauseTimer() {
    _timer?.cancel();
    state = state.copyWith(isRunning: false);
  }

  void resetTimer() {
    pauseTimer();
    final initialSeconds = state.phase == PomodoroPhase.play
        ? state.playDurationMinutes * 60
        : state.focusDurationMinutes * 60;
    state = state.copyWith(remainingSeconds: initialSeconds);
  }

  void _switchPhase() {
    _timer?.cancel();
    if (state.phase == PomodoroPhase.play) {
      // Switch from Play to Focus Time
      state = state.copyWith(
        phase: PomodoroPhase.focus,
        remainingSeconds: state.focusDurationMinutes * 60,
        isRunning: true,
      );
    } else {
      // Switch from Focus Time to Play Time
      state = state.copyWith(
        phase: PomodoroPhase.play,
        remainingSeconds: state.playDurationMinutes * 60,
        completedFocusCount: state.completedFocusCount + 1,
        isRunning: true,
      );
    }
    startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final pomodoroProvider =
    StateNotifierProvider<PomodoroNotifier, PomodoroState>((ref) {
  return PomodoroNotifier();
});
