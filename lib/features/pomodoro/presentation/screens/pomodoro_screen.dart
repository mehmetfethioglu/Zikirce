import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/pomodoro/providers/pomodoro_provider.dart';

class PomodoroScreen extends ConsumerWidget {
  const PomodoroScreen({super.key});

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pomodoroProvider);
    final notifier = ref.read(pomodoroProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final totalDuration = state.phase == PomodoroPhase.play
        ? state.playDurationMinutes * 60
        : state.focusDurationMinutes * 60;
    final progress = totalDuration > 0
        ? 1.0 - (state.remainingSeconds / totalDuration)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Odak & Zaman Dengesi ⏳",
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                // Pomodoro Enable Switch Card
                Card(
                  child: SwitchListTile(
                    activeThumbColor: AppColors.emeraldGreen,
                    title: Text(
                      "Pomodoro Zaman Kontrolü",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                    subtitle: Text(
                      "Serbest zaman ve odaklanma dengesini kurar.",
                      style: TextStyle(
                        color: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.color
                            ?.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                    ),
                    value: state.isEnabled,
                    onChanged: (val) => notifier.toggleEnabled(val),
                  ),
                ),
                const SizedBox(height: 24),

                // Timer Visual Ring
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 240,
                      height: 240,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 12,
                        backgroundColor: isDark ? Colors.white10 : Colors.black12,
                        color: state.phase == PomodoroPhase.play
                            ? AppColors.emeraldGreen
                            : AppColors.warmOchre,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          state.phase == PomodoroPhase.play
                              ? "🎮 OYUN / SERBEST ZAMAN"
                              : "🎯 ODAKLANMA ZAMANI",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: state.phase == PomodoroPhase.play
                                ? AppColors.emeraldGreen
                                : AppColors.warmOchre,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatTime(state.remainingSeconds),
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Tamamlanan Odak: ${state.completedFocusCount}",
                          style: TextStyle(
                            color: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.color
                                ?.withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Action Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FloatingActionButton.large(
                      heroTag: "play_pause",
                      backgroundColor: AppColors.emeraldGreen,
                      foregroundColor: Colors.white,
                      onPressed: () {
                        if (state.isRunning) {
                          notifier.pauseTimer();
                        } else {
                          notifier.startTimer();
                        }
                      },
                      child: Icon(
                        state.isRunning ? Icons.pause : Icons.play_arrow,
                        size: 36,
                      ),
                    ),
                    const SizedBox(width: 24),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: isDark
                            ? AppColors.darkSurface
                            : AppColors.lightCard,
                        padding: const EdgeInsets.all(16),
                      ),
                      onPressed: () => notifier.resetTimer(),
                      icon: Icon(Icons.refresh,
                          color: Theme.of(context).textTheme.bodyLarge?.color),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Duration Configuration Sliders
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "⚙️ Süre & Denge Ayarları",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.emeraldGreen,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Oyun Süresi: ${state.playDurationMinutes} dk",
                              style: TextStyle(
                                color: Theme.of(context).textTheme.bodyLarge?.color,
                              ),
                            ),
                            Text(
                              "Odak Süresi: ${state.focusDurationMinutes} dk",
                              style: TextStyle(
                                color: Theme.of(context).textTheme.bodyLarge?.color,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Preset buttons
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              backgroundColor: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightCard,
                              label: Text(
                                "10 dk Oyun / 50 dk Odak (Varsayılan)",
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                                  fontSize: 11,
                                ),
                              ),
                              onPressed: () => notifier.updateDurations(
                                  playMinutes: 10, focusMinutes: 50),
                            ),
                            ActionChip(
                              backgroundColor: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightCard,
                              label: Text(
                                "5 dk Oyun / 25 dk Odak",
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                                  fontSize: 11,
                                ),
                              ),
                              onPressed: () => notifier.updateDurations(
                                  playMinutes: 5, focusMinutes: 25),
                            ),
                            ActionChip(
                              backgroundColor: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightCard,
                              label: Text(
                                "20 dk Oyun / 300 dk (Ebeveyn)",
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                                  fontSize: 11,
                                ),
                              ),
                              onPressed: () => notifier.updateDurations(
                                  playMinutes: 20, focusMinutes: 300),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
