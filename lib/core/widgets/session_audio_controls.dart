import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/progress/state/progress_controller.dart';
import '../../features/session/presentation/widgets/session_power_orb.dart';
import '../theme/app_palette.dart';
import 'game_keycaps.dart';

enum _SessionAudioButtonStyle { arenaOrb, keycap }

/// Quick 1-tap mute/unmute button (plus long-press fine-grained audio sheet)
/// for all active gameplay headers.
class SessionAudioButton extends ConsumerWidget {
  const SessionAudioButton.arenaOrb({super.key, this.size = 38})
      : _style = _SessionAudioButtonStyle.arenaOrb;

  const SessionAudioButton.keycap({super.key, this.size = 36})
      : _style = _SessionAudioButtonStyle.keycap;

  final _SessionAudioButtonStyle _style;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (soundOn, musicOn) = ref.watch(
      progressControllerProvider.select(
        (s) => (s.progress.soundEnabled, s.progress.musicEnabled),
      ),
    );
    final isMuted = !soundOn && !musicOn;
    final icon = isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded;
    final label = isMuted ? 'Sesi aç' : 'Sesi kapat';
    final tooltip = isMuted
        ? 'Sesi aç (uzun bas: ses ayarları)'
        : 'Sesi kapat (uzun bas: ses ayarları)';

    void onTap() {
      unawaited(ref.read(progressControllerProvider.notifier).toggleMuteAll());
    }

    void onLongPress() {
      unawaited(showSessionAudioSheet(context));
    }

    final Widget control = switch (_style) {
      _SessionAudioButtonStyle.arenaOrb => SessionHeaderOrb(
          onPressed: onTap,
          onLongPress: onLongPress,
          icon: icon,
          iconColor: isMuted ? const Color(0xFFE7A84E) : Colors.white,
          tooltip: tooltip,
          size: size,
        ),
      _SessionAudioButtonStyle.keycap => GameKeycapButton(
          onPressed: onTap,
          onLongPress: onLongPress,
          icon: icon,
          foregroundColor:
              isMuted ? context.palette.coral : context.palette.ink,
          tooltip: tooltip,
          size: size,
        ),
    };

    return Semantics(
      button: true,
      toggled: isMuted,
      label: label,
      excludeSemantics: true,
      child: control,
    );
  }
}

/// Compact bottom sheet allowing players to toggle background music, SFX, and
/// voice narration independently without leaving an active session.
Future<void> showSessionAudioSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _SessionAudioSheet(),
  );
}

class _SessionAudioSheet extends ConsumerWidget {
  const _SessionAudioSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final controller = ref.read(progressControllerProvider.notifier);
    final isMuted = !progress.soundEnabled && !progress.musicEnabled;

    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: palette.border, width: 1.3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: isMuted ? palette.coral : palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Oturum Ses Ayarları',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: palette.ink,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: controller.toggleMuteAll,
                  icon: Icon(
                    isMuted ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    size: 18,
                  ),
                  label: Text(isMuted ? 'Sesleri Aç' : 'Tüm Sesleri Kapat'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fon Müziği'),
              secondary: const Icon(Icons.music_note_rounded),
              value: progress.musicEnabled,
              onChanged: controller.setMusicEnabled,
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ses Efektleri'),
              secondary: const Icon(Icons.graphic_eq_rounded),
              value: progress.soundEnabled,
              onChanged: controller.setSoundEnabled,
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sesli Anlatım'),
              subtitle: Text(
                progress.soundEnabled
                    ? 'Kelime ve anlam seslendirmesi'
                    : 'Ses efektleri kapalıyken otomatik susar',
              ),
              secondary: const Icon(Icons.record_voice_over_rounded),
              value: progress.voiceNarrationEnabled,
              onChanged: controller.setVoiceNarrationEnabled,
            ),
          ],
            ),
          ),
        ),
      ),
    );
  }
}
