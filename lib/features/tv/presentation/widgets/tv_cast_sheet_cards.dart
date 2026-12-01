import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/tv_cast_provider.dart';

/// Header row for [TvCastSheet].
class TvCastSheetHeader extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final bool isConnected;
  final VoidCallback onClose;

  const TvCastSheetHeader({
    super.key,
    required this.colors,
    required this.isTr,
    required this.isConnected,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            isConnected ? Icons.cast_connected_rounded : Icons.cast_rounded,
            color: colors.accent,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isTr ? "TV'ye Yansıt (Büyük Ekran)" : 'Cast to TV (Big Screen)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isTr
                    ? 'Android olmayan akıllı TV’lerde Zikirce TV görünümünü yansıtın'
                    : 'Mirror Zikirce TV onto non-Android smart TVs',
                style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: isTr ? 'Kapat' : 'Close',
          child: Tooltip(
            message: isTr ? 'Kapat' : 'Close',
            child: InkWell(
              key: const Key('tv_cast_sheet_close_button'),
              onTap: onClose,
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: Icon(Icons.close_rounded, size: 20, color: colors.secondaryTextAlt),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Active mirroring summary card for [TvCastSheet].
class TvCastConnectedCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final bool isTr;
  final TvCastState castState;
  final VoidCallback onContinue;
  final VoidCallback onSwitchDevice;

  const TvCastConnectedCard({
    super.key,
    required this.colors,
    required this.isDark,
    required this.isTr,
    required this.castState,
    required this.onContinue,
    required this.onSwitchDevice,
  });

  @override
  Widget build(BuildContext context) {
    final successColor = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
    final deviceLabel = castState.deviceName ?? (isTr ? 'Harici TV Ekranı' : 'External TV Display');
    final typeLabel = castState.connectionType == TvCastConnectionType.wired
        ? (isTr ? 'Kablolu (HDMI / USB-C)' : 'Wired (HDMI / USB-C)')
        : (isTr ? 'Kablosuz Yansıtma' : 'Wireless Mirroring');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: successColor.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: successColor.withValues(alpha: 0.45), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ConnectedStatusHeader(
            colors: colors,
            successColor: successColor,
            isTr: isTr,
            typeLabel: typeLabel,
          ),
          const SizedBox(height: 6),
          Text(
            deviceLabel,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colors.secondaryText),
          ),
          const SizedBox(height: 12),
          _ConnectedActionsRow(
            colors: colors,
            isTr: isTr,
            onContinue: onContinue,
            onSwitchDevice: onSwitchDevice,
          ),
        ],
      ),
    );
  }
}

class _ConnectedStatusHeader extends StatelessWidget {
  final AppThemeColors colors;
  final Color successColor;
  final bool isTr;
  final String typeLabel;

  const _ConnectedStatusHeader({
    required this.colors,
    required this.successColor,
    required this.isTr,
    required this.typeLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.check_circle_rounded, color: successColor, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            isTr ? "TV'ye Yansıtılıyor" : 'Mirroring to TV',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: colors.primaryText),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: successColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            typeLabel,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: successColor),
          ),
        ),
      ],
    );
  }
}

class _ConnectedActionsRow extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final VoidCallback onContinue;
  final VoidCallback onSwitchDevice;

  const _ConnectedActionsRow({
    required this.colors,
    required this.isTr,
    required this.onContinue,
    required this.onSwitchDevice,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: onContinue,
            child: Text(
              isTr ? 'Büyük Ekranda Devam Et' : 'Continue on Big Screen',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.primaryText,
            side: BorderSide(color: colors.borderStroke),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onSwitchDevice,
          child: Text(
            isTr ? 'Cihaz Değiştir' : 'Switch TV',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Fallback instructions banner shown when the OS cast picker cannot be launched.
class TvCastFallbackHintCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const TvCastFallbackHintCard({
    super.key,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Text(
        isTr
            ? 'Cihazınız sistem yansıtma penceresini doğrudan açmaya izin vermediyse, telefonun Hızlı Ayarlar panelinden «Yayınla / Smart View / Ekran Yansıtma» seçeneğini kullanabilirsiniz.'
            : 'If your device did not open the cast sheet automatically, open Quick Settings and tap Cast / Smart View / Screen Mirroring.',
        style: TextStyle(fontSize: 11.5, height: 1.35, color: colors.secondaryTextAlt),
      ),
    );
  }
}
