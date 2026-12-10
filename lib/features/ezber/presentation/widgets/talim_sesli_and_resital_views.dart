import 'package:flutter/material.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

/// Voice recitation talim mode view with audio listen and mic recording controls.
class TalimSesliModeView extends StatelessWidget {
  final String displayText;
  final bool isRecording;
  final bool hasUserRecording;
  final bool isPlayingUserRecording;
  final Color cardBg;
  final Color primaryTextColor;
  final String arabicFont;
  final VoidCallback onTogglePlayRecording;
  final VoidCallback onPlayHafizAudio;
  final VoidCallback onToggleRecord;
  final VoidCallback? onShareRecording;

  const TalimSesliModeView({
    super.key,
    required this.displayText,
    required this.isRecording,
    required this.hasUserRecording,
    required this.isPlayingUserRecording,
    required this.cardBg,
    required this.primaryTextColor,
    required this.arabicFont,
    required this.onTogglePlayRecording,
    required this.onPlayHafizAudio,
    required this.onToggleRecord,
    this.onShareRecording,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const purple = Color(0xFFA855F7);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: purple.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: purple.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.record_voice_over_rounded, color: purple, size: 16),
                SizedBox(width: 6),
                Text(
                  'Tilaveti Dinleyin ve Mikrofona Basarak Okuyun',
                  style: TextStyle(color: purple, fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: purple, width: 1.5),
            boxShadow: [BoxShadow(color: purple.withValues(alpha: 0.1), blurRadius: 14, offset: const Offset(0, 4))],
          ),
          child: QuranStyleArabicText(
            text: displayText,
            textAlign: TextAlign.center,
            fontFamilyOverride: arabicFont,
            fontSize: 24,
            boldOverride: true,
            color: primaryTextColor,
            height: 2.0,
          ),
        ),
        const SizedBox(height: 20),
        if (hasUserRecording)
          _UserRecordingStatusBanner(
            isPlayingUserRecording: isPlayingUserRecording,
            onTogglePlayRecording: onTogglePlayRecording,
            onShareRecording: onShareRecording,
          ),
        const SizedBox(height: 20),
        _TalimVoiceActionButtons(
          isDark: isDark,
          isRecording: isRecording,
          onPlayHafizAudio: onPlayHafizAudio,
          onToggleRecord: onToggleRecord,
        ),
      ],
    );
  }
}

class _UserRecordingStatusBanner extends StatelessWidget {
  final bool isPlayingUserRecording;
  final VoidCallback onTogglePlayRecording;
  final VoidCallback? onShareRecording;

  const _UserRecordingStatusBanner({
    required this.isPlayingUserRecording,
    required this.onTogglePlayRecording,
    this.onShareRecording,
  });

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF10B981);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: green.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.mic_rounded, color: green, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Ses Kaydınız Alındı',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: green),
            ),
          ),
          if (onShareRecording != null) ...[
            IconButton(
              icon: const Icon(Icons.share_rounded, color: green, size: 18),
              tooltip: 'Hocaya Gönder',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onShareRecording,
            ),
            const SizedBox(width: 8),
          ],
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: Icon(isPlayingUserRecording ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 16),
            label: Text(
              isPlayingUserRecording ? 'Durdur' : 'Kaydımı Dinle',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            onPressed: onTogglePlayRecording,
          ),
        ],
      ),
    );
  }
}

class _TalimVoiceActionButtons extends StatelessWidget {
  final bool isDark;
  final bool isRecording;
  final VoidCallback onPlayHafizAudio;
  final VoidCallback onToggleRecord;

  const _TalimVoiceActionButtons({
    required this.isDark,
    required this.isRecording,
    required this.onPlayHafizAudio,
    required this.onToggleRecord,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? const Color(0xFF004D40) : const Color(0xFFE0F2F1),
              foregroundColor: const Color(0xFF00897B),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.headphones_rounded, size: 20),
            label: const Text('Kurra Hafız', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            onPressed: onPlayHafizAudio,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isRecording ? const Color(0xFFEF4444) : const Color(0xFFA855F7),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: isRecording ? 6 : 2,
              shadowColor: isRecording ? Colors.red.withValues(alpha: 0.5) : const Color(0xFFA855F7).withValues(alpha: 0.3),
            ),
            icon: Icon(isRecording ? Icons.stop_rounded : Icons.mic_rounded, size: 20),
            label: Text(
              isRecording ? 'Kaydı Durdur' : 'Kaydet',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            onPressed: onToggleRecord,
          ),
        ),
      ],
    );
  }
}

/// Sayfa Sonu Resitali summary overlay shown at page completion.
class TalimResitalOverlay extends StatelessWidget {
  final bool isPromotionAchieved;
  final int resitalScore;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onComplete;

  const TalimResitalOverlay({
    super.key,
    required this.isPromotionAchieved,
    required this.resitalScore,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = isPromotionAchieved ? const Color(0xFF10B981) : const Color(0xFFF59E0B);

    return Container(
      color: Colors.black.withValues(alpha: 0.75),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: statusColor, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.15), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(isPromotionAchieved ? '🟢' : '🟡', style: const TextStyle(fontSize: 32)),
            ),
            const SizedBox(height: 16),
            Text('Sayfa Sonu Resitali', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor)),
            const SizedBox(height: 8),
            Text(
              isPromotionAchieved
                  ? 'Tebrikler! %$resitalScore doğruluk oranı ile bu sayfa Has (🟢) seviyesine terfi ettirildi.'
                  : 'Tebrikler! Oturumu tamamladınız (Başarı: %$resitalScore). Statü yükselmesi için %70 üzeri baraj önerilir.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: secondaryTextColor, height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Text('Başarı Skoru: %$resitalScore', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: statusColor)),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: statusColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: onComplete,
              child: const Text('Oturumu Tamamla & Kaydet', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
