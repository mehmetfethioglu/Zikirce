import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/tv_cast_provider.dart';
import 'tv_cast_sheet_cards.dart';
import 'tv_cast_sheet_guides.dart';

/// Zikirce TV modunda harici televizyona (Samsung Smart View, LG Screen Share,
/// Miracast, Apple TV, AirPlay 2, Chromecast, HDMI/USB-C) ekran yansıtmayı
/// yöneten modal pencere.
class TvCastSheet extends ConsumerStatefulWidget {
  const TvCastSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const TvCastSheet(),
    );
  }

  @override
  ConsumerState<TvCastSheet> createState() => _TvCastSheetState();
}

class _TvCastSheetState extends ConsumerState<TvCastSheet> {
  Timer? _autoCloseTimer;
  bool _pickerFallbackHintVisible = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(tvCastProvider.notifier).refreshStatus());
  }

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleOpenPicker() async {
    HapticService.tapClick();
    final opened = await ref.read(tvCastProvider.notifier).openCastPicker();
    if (!opened && mounted) {
      setState(() => _pickerFallbackHintVisible = true);
    }
  }

  void _scheduleAutoCloseOnMirroring() {
    _autoCloseTimer?.cancel();
    _autoCloseTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TvCastState>(tvCastProvider, (prev, next) {
      if (prev != null && !prev.isVisualMirroring && next.isVisualMirroring) {
        _scheduleAutoCloseOnMirroring();
      }
    });

    final castState = ref.watch(tvCastProvider);
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTr = AppLocalizations.of(context).isTurkish;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: screenHeight * 0.9),
          child: Material(
            color: Colors.transparent,
            child: _TvCastSheetBody(
              colors: colors,
              isDark: isDark,
              isTr: isTr,
              castState: castState,
              pickerFallbackHintVisible: _pickerFallbackHintVisible,
              onOpenPicker: _handleOpenPicker,
              onClose: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    );
  }
}

class _TvCastSheetBody extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final bool isTr;
  final TvCastState castState;
  final bool pickerFallbackHintVisible;
  final VoidCallback onOpenPicker;
  final VoidCallback onClose;

  const _TvCastSheetBody({
    required this.colors,
    required this.isDark,
    required this.isTr,
    required this.castState,
    required this.pickerFallbackHintVisible,
    required this.onOpenPicker,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.borderStroke, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStroke,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TvCastSheetHeader(
              colors: colors,
              isTr: isTr,
              isConnected: castState.isVisualMirroring,
              onClose: onClose,
            ),
            const SizedBox(height: 14),
            if (castState.isVisualMirroring)
              TvCastConnectedCard(
                colors: colors,
                isDark: isDark,
                isTr: isTr,
                castState: castState,
                onContinue: onClose,
                onSwitchDevice: onOpenPicker,
              )
            else ...[
              if (castState.connectionType == TvCastConnectionType.airplayAudio) ...[
                TvCastAirPlayAudioNotice(
                  colors: colors,
                  isTr: isTr,
                  deviceName: castState.deviceName,
                ),
                const SizedBox(height: 10),
              ],
              if (castState.isIos)
                TvCastIosGuideCard(colors: colors, isTr: isTr)
              else
                TvCastAndroidGuideCard(colors: colors, isTr: isTr),
              const SizedBox(height: 12),
              _TvCastPickerButton(
                colors: colors,
                isTr: isTr,
                castState: castState,
                onOpenPicker: onOpenPicker,
              ),
            ],
            if (pickerFallbackHintVisible) ...[
              const SizedBox(height: 10),
              TvCastFallbackHintCard(colors: colors, isTr: isTr),
            ],
            const SizedBox(height: 8),
            TextButton(
              key: const Key('tv_cast_skip_button'),
              onPressed: onClose,
              child: Text(
                isTr ? 'Şimdilik Bu Cihazda Kullan' : 'Use on This Device for Now',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: colors.secondaryTextAlt,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TvCastPickerButton extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;
  final TvCastState castState;
  final VoidCallback onOpenPicker;

  const _TvCastPickerButton({
    required this.colors,
    required this.isTr,
    required this.castState,
    required this.onOpenPicker,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      key: const Key('tv_cast_open_picker_button'),
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
      onPressed: castState.isOpeningPicker ? null : onOpenPicker,
      icon: castState.isOpeningPicker
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.cast_rounded, size: 20),
      label: Text(
        castState.isIos
            ? (isTr ? 'AirPlay TV / Ses Cihazı Seç' : 'Select AirPlay TV / Audio')
            : (isTr ? 'TV / Ekran Yansıtma Seçicisini Aç' : 'Open TV / Screen Cast Picker'),
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}
