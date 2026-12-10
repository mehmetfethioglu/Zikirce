/// Playback state snapshot for [KuranAudioNotifier].
class KuranAudioState {
  final bool isPlaying;
  final bool isLoading;
  final int currentSurahId;
  final int currentAyahId;
  final int? currentPageId;
  final int currentWordOrder;
  final int activeWordDurationMs;
  final double playbackSpeed;
  final double playbackProgress;
  final bool isBarVisible;
  final bool isAutoFollowEnabled;

  KuranAudioState({
    this.isPlaying = false,
    this.isLoading = false,
    this.currentSurahId = 1,
    this.currentAyahId = 1,
    this.currentPageId,
    this.currentWordOrder = 0,
    this.activeWordDurationMs = 500,
    this.playbackSpeed = 1.0,
    this.playbackProgress = 0.0,
    this.isBarVisible = false,
    this.isAutoFollowEnabled = true,
  });

  KuranAudioState copyWith({
    bool? isPlaying,
    bool? isLoading,
    int? currentSurahId,
    int? currentAyahId,
    int? currentPageId,
    bool clearCurrentPageId = false,
    int? currentWordOrder,
    int? activeWordDurationMs,
    double? playbackSpeed,
    double? playbackProgress,
    bool? isBarVisible,
    bool? isAutoFollowEnabled,
  }) {
    return KuranAudioState(
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      currentSurahId: currentSurahId ?? this.currentSurahId,
      currentAyahId: currentAyahId ?? this.currentAyahId,
      currentPageId:
          clearCurrentPageId ? null : (currentPageId ?? this.currentPageId),
      currentWordOrder: currentWordOrder ?? this.currentWordOrder,
      activeWordDurationMs: activeWordDurationMs ?? this.activeWordDurationMs,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      playbackProgress: playbackProgress ?? this.playbackProgress,
      isBarVisible: isBarVisible ?? this.isBarVisible,
      isAutoFollowEnabled: isAutoFollowEnabled ?? this.isAutoFollowEnabled,
    );
  }
}
