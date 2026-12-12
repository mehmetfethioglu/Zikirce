import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/voice_pantry_input_service.dart';

/// Compact microphone button invoking Turkish speech recognition for pantry quick entry.
class VoicePantryMicButton extends StatefulWidget {
  final ValueChanged<String> onTranscriptCaptured;

  const VoicePantryMicButton({
    super.key,
    required this.onTranscriptCaptured,
  });

  @override
  State<VoicePantryMicButton> createState() => _VoicePantryMicButtonState();
}

class _VoicePantryMicButtonState extends State<VoicePantryMicButton> {
  bool _listening = false;

  Future<void> _handlePressed() async {
    if (_listening) return;
    setState(() => _listening = true);
    try {
      final available = await VoicePantryInputService.instance.isAvailable();
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bu cihazda sesli giriş servisi bulunamadı; yazarak toplu ekleyebilirsin.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final transcript = await VoicePantryInputService.instance.listenRawTurkish();
      if (!mounted) return;
      if (transcript != null && transcript.trim().isNotEmpty) {
        widget.onTranscriptCaptured(transcript.trim());
      }
    } finally {
      if (mounted) {
        setState(() => _listening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Sesle ürün ekle',
      child: Semantics(
        button: true,
        label: 'Sesli ürün girişi',
        child: InkWell(
          onTap: _listening ? null : _handlePressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 42,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryEmerald.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primaryEmerald.withValues(alpha: 0.35),
              ),
            ),
            child: Center(
              child: _listening
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryEmerald,
                      ),
                    )
                  : const Icon(
                      Icons.mic_rounded,
                      color: AppColors.primaryEmerald,
                      size: 21,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
