import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/qibla_models.dart';
import '../../providers/qibla_providers.dart';
import '../widgets/qibla_app_bar_actions.dart';
import '../widgets/qibla_bottom_controls_row.dart';
import '../widgets/qibla_calibration_sheet.dart';
import '../widgets/qibla_location_safety_banner.dart';
import '../widgets/qibla_scenario_stepper_bar.dart';
import '../widgets/qibla_status_and_metrics.dart';

class QiblaCompassScreen extends ConsumerStatefulWidget {
  final double? userLat;
  final double? userLng;

  const QiblaCompassScreen({
    super.key,
    this.userLat,
    this.userLng,
  });

  @override
  ConsumerState<QiblaCompassScreen> createState() => _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends ConsumerState<QiblaCompassScreen>
    with WidgetsBindingObserver {
  QiblaParams get _params => QiblaParams(
        userLat: widget.userLat,
        userLng: widget.userLng,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        widget.userLat == null &&
        widget.userLng == null) {
      final current = ref.read(qiblaControllerProvider(_params));
      if (current.locationSource != QiblaLocationSource.gps) {
        ref
            .read(qiblaControllerProvider(_params).notifier)
            .refreshGpsLocation(requestPermission: false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final params = _params;
    final colors = context.colors;
    final l10n = context.l10n;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final showLocationInAppBar = screenWidth >= 350;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        backgroundColor: colors.pageBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: colors.primaryText,
                  size: 20,
                ),
              )
            : null,
        titleSpacing: Navigator.of(context).canPop() ? 0 : 16,
        title: Row(
          children: <Widget>[
            Flexible(
              child: Text(
                l10n.qibla3DTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.primaryText,
                  fontSize: screenWidth < 360 ? 15.5 : 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (showLocationInAppBar) ...<Widget>[
              const SizedBox(width: 8),
              Flexible(
                child: QiblaAppBarLocationBadge(params: params),
              ),
            ],
          ],
        ),
        actions: <Widget>[
          QiblaFigureModeAction(params: params),
          QiblaSoundToggleAction(params: params),
          IconButton(
            key: const Key('qibla_calibration_info_btn'),
            tooltip: l10n.qiblaCalibrateTitle,
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            padding: const EdgeInsets.only(left: 4, right: 10),
            onPressed: () {
              final currentState = ref.read(qiblaControllerProvider(params));
              QiblaCalibrationSheet.show(context, currentState);
            },
            icon: Icon(
              Icons.help_outline_rounded,
              color: colors.secondaryTextAlt,
              size: 20,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _QiblaCompassResponsiveBody(params: params),
      ),
    );
  }
}

class _QiblaCompassResponsiveBody extends StatelessWidget {
  final QiblaParams params;

  const _QiblaCompassResponsiveBody({required this.params});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSideBySide =
            constraints.maxWidth >= 560 && constraints.maxHeight < 480;
        final isNarrow = constraints.maxWidth < 360;

        if (isSideBySide) {
          final dialSize = math
              .min(constraints.maxHeight - 20, constraints.maxWidth * 0.48)
              .clamp(160.0, 320.0);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        QiblaStatusPillSection(
                          params: params,
                          showInteractiveHint: false,
                        ),
                        QiblaLocationSafetyBanner(params: params),
                        const SizedBox(height: 8),
                        QiblaScenarioStepperBar(params: params, compact: true),
                        const SizedBox(height: 10),
                        QiblaMetricsRow(params: params, compact: true),
                        const SizedBox(height: 10),
                        QiblaBottomControlsRow(params: params),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  key: const Key('qibla_compass_dial'),
                  width: dialSize,
                  height: dialSize,
                  child: Qibla3DStage(params: params),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
            isNarrow ? 10 : 16,
            6,
            isNarrow ? 10 : 16,
            12,
          ),
          child: Column(
            children: <Widget>[
              QiblaStatusPillSection(
                params: params,
                showInteractiveHint: true,
              ),
              QiblaLocationSafetyBanner(params: params),
              const SizedBox(height: 6),
              QiblaScenarioStepperBar(params: params, compact: isNarrow),
              const SizedBox(height: 4),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, dialBox) {
                    final w = math.min(dialBox.maxWidth, 440.0);
                    final h = math.min(dialBox.maxHeight, 440.0);
                    return Center(
                      child: SizedBox(
                        key: const Key('qibla_compass_dial'),
                        width: w,
                        height: h,
                        child: Qibla3DStage(params: params),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              QiblaMetricsRow(params: params, compact: isNarrow),
              const SizedBox(height: 8),
              QiblaBottomControlsRow(params: params),
            ],
          ),
        );
      },
    );
  }
}
