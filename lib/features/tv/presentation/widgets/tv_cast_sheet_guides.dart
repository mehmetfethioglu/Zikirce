import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Supported wireless/wired targets guide card for Android devices.
class TvCastAndroidGuideCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const TvCastAndroidGuideCard({
    super.key,
    required this.colors,
    required this.isTr,
  });

  static const List<String> _supportedTargets = [
    'Samsung Smart View',
    'LG Screen Share',
    'Miracast',
    'Chromecast',
    'HDMI / USB-C',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _supportedTargets
                .map(
                  (label) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors.accentText,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          Text(
            isTr
                ? 'Telefonunuz ve TV’niz aynı Wi-Fi ağındayken aşağıdaki butondan TV’nizi seçin; Zikirce TV tam ekran yatay düzeniyle doğrudan büyük ekrana yansıtılır.'
                : 'Make sure your phone and TV are on the same Wi-Fi network, then select your TV below to mirror Zikirce TV in full-screen landscape.',
            style: TextStyle(fontSize: 12, height: 1.35, color: colors.secondaryText),
          ),
        ],
      ),
    );
  }
}

/// Step-by-step AirPlay 2 & wired mirroring guide card for iOS devices.
class TvCastIosGuideCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const TvCastIosGuideCard({
    super.key,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AirPlay 2 TV (Samsung, LG, Sony, Apple TV)',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          _IosStepRow(
            number: '1',
            text: isTr
                ? "Ekranın sağ üst köşesinden Denetim Merkezi'ni aşağı kaydırın."
                : 'Swipe down from the top-right corner to open Control Center.',
            colors: colors,
          ),
          const SizedBox(height: 6),
          _IosStepRow(
            number: '2',
            text: isTr
                ? "«Ekran Yansıtma» simgesine dokunup TV'nizi seçin; bağlanınca bu pencere otomatik kapanır."
                : 'Tap «Screen Mirroring» and choose your TV; this sheet closes once connected.',
            colors: colors,
          ),
          const SizedBox(height: 8),
          Text(
            isTr
                ? 'Kablolu bağlantı için HDMI / USB-C adaptörü taktığınızda büyük ekran otomatik algılanır.'
                : 'For wired connections, plug in an HDMI / USB-C adapter to mirror automatically.',
            style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _IosStepRow extends StatelessWidget {
  final String number;
  final String text;
  final AppThemeColors colors;

  const _IosStepRow({
    required this.number,
    required this.text,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.accent.withValues(alpha: 0.16),
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: colors.accentText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, height: 1.3, color: colors.secondaryText),
          ),
        ),
      ],
    );
  }
}

/// Notice banner shown when only AirPlay audio is connected without screen mirroring.
class TvCastAirPlayAudioNotice extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final String? deviceName;

  const TvCastAirPlayAudioNotice({
    super.key,
    required this.colors,
    required this.isTr,
    required this.deviceName,
  });

  @override
  Widget build(BuildContext context) {
    final target = deviceName ?? 'AirPlay';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.speaker_group_rounded, color: colors.accent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isTr
                  ? '$target ses çıkışı bağlı. Tam ekran görüntü için Denetim Merkezi → Ekran Yansıtma seçeneğini açın.'
                  : '$target audio is connected. For full-screen video, enable Control Center → Screen Mirroring.',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
