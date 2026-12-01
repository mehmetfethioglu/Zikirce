import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/prayer_tracking_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/prayer_providers.dart';
import 'bulk_kaza_prompt_steps.dart';

class BulkKazaPromptDialog extends ConsumerStatefulWidget {
  final List<String> olderDates;

  const BulkKazaPromptDialog({
    super.key,
    required this.olderDates,
  });

  /// Shows the bulk kaza prompt dialog for dates > 3 days ago.
  static Future<void> show(
    BuildContext context, {
    required List<String> olderDates,
  }) async {
    if (olderDates.isEmpty) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (ctx) => BulkKazaPromptDialog(olderDates: olderDates),
    );
  }

  @override
  ConsumerState<BulkKazaPromptDialog> createState() => _BulkKazaPromptDialogState();
}

class _BulkKazaPromptDialogState extends ConsumerState<BulkKazaPromptDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  bool _isStepTwo = false;
  bool _isSubmitting = false;

  static const List<String> _kazaPrayerTypes = [
    'Sabah',
    'Öğle',
    'İkindi',
    'Akşam',
    'Yatsı',
    'Vitir',
  ];

  static const Map<String, (String icon, String color)> _kazaPrayerMeta = {
    'Sabah': ('🌙', '#C1D9F9'),
    'Öğle': ('☀️', '#F7D6A7'),
    'İkindi': ('🌤️', '#F3B29B'),
    'Akşam': ('🌆', '#D0C4DF'),
    'Yatsı': ('🌃', '#E1C5ED'),
    'Vitir': ('✨', '#F4E2C7'),
  };

  final Map<String, int> _kazaCounts = {};

  @override
  void initState() {
    super.initState();
    // Default initial counter to the number of missing days
    for (final p in _kazaPrayerTypes) {
      _kazaCounts[p] = widget.olderDates.length;
    }

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _scaleAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleRejectOlderDays() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final db = ref.read(databaseProvider);
      await PrayerTrackingService.resolveOlderDaysAsCompleted(db, widget.olderDates);

      // Invalidate providers
      ref.invalidate(pendingPastDaysProvider);
      ref.invalidate(todayPrayersProvider);

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    } catch (e) {
      debugPrint('[BulkKazaPromptDialog] Reject error: $e');
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleSaveBulkKaza() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final db = ref.read(databaseProvider);
      await PrayerTrackingService.applyBulkKazaForOlderDays(
        db,
        widget.olderDates,
        _kazaCounts,
      );

      // Invalidate providers
      ref.invalidate(kazaPrayersStreamProvider);
      ref.invalidate(kazaSummaryProvider);
      ref.invalidate(pendingPastDaysProvider);
      ref.invalidate(todayPrayersProvider);

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    } catch (e) {
      debugPrint('[BulkKazaPromptDialog] Save bulk kaza error: $e');
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Center(
          child: ScaleTransition(
            scale: _scaleAnim,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                child: Container(
                  width: 360,
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.85,
                  ),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: colors.borderStroke.withValues(alpha: 0.5),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.18),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: AnimatedCrossFade(
                    duration: const Duration(milliseconds: 250),
                    crossFadeState: _isStepTwo ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                    firstChild: BulkKazaStepOneContent(
                      colors: colors,
                      isDark: isDark,
                      olderDatesCount: widget.olderDates.length,
                      isSubmitting: _isSubmitting,
                      onRejectOlderDays: _handleRejectOlderDays,
                      onProceedToStepTwo: () => setState(() => _isStepTwo = true),
                    ),
                    secondChild: BulkKazaStepTwoContent(
                      colors: colors,
                      kazaPrayerTypes: _kazaPrayerTypes,
                      kazaPrayerMeta: _kazaPrayerMeta,
                      kazaCounts: _kazaCounts,
                      isSubmitting: _isSubmitting,
                      onBack: () => setState(() => _isStepTwo = false),
                      onAdjustCount: (prayer, delta) {
                        setState(() {
                          final current = _kazaCounts[prayer] ?? 0;
                          final next = current + delta;
                          if (next >= 0) {
                            _kazaCounts[prayer] = next;
                          }
                        });
                      },
                      onSubmit: _handleSaveBulkKaza,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
