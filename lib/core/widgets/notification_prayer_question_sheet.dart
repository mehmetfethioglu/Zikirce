import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/gamification/providers/gamification_providers.dart';
import '../../features/namaz_vakitleri/providers/prayer_providers.dart';
import '../localization/app_localizations.dart';
import '../providers/database_provider.dart';
import '../services/prayer_tracking_service.dart';
import '../theme/app_theme_colors.dart';

/// Shared drag handle used inside notification modal sheets.
class NotificationSheetHandle extends StatelessWidget {
  final Color borderColor;

  const NotificationSheetHandle({super.key, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: borderColor,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

/// Interactive Yes/Kaza prompt sheet shown for missed-prayer follow-up notifications.
class NotificationPrayerQuestionSheet extends ConsumerStatefulWidget {
  final String prayerName;
  final String? dateStr;

  const NotificationPrayerQuestionSheet({
    super.key,
    required this.prayerName,
    this.dateStr,
  });

  @override
  ConsumerState<NotificationPrayerQuestionSheet> createState() =>
      _NotificationPrayerQuestionSheetState();
}

class _NotificationPrayerQuestionSheetState
    extends ConsumerState<NotificationPrayerQuestionSheet> {
  bool _isSubmitting = false;

  String get _effectiveDateStr {
    final trimmed = widget.dateStr?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _handleAnswer(bool answeredYes) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final db = ref.read(databaseProvider);
      await PrayerTrackingService.answerPrayerQuestion(
        db,
        _effectiveDateStr,
        widget.prayerName,
        answeredYes,
      );
      ref.invalidate(todayPrayersProvider);
      ref.invalidate(kazaPrayersStreamProvider);
      ref.invalidate(kazaSummaryProvider);
      ref.invalidate(namazStreakProvider);
      ref.invalidate(dailyGoalsStatusProvider);
    } catch (e) {
      debugPrint('[NotificationPrayerQuestionSheet] answer error: $e');
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NotificationSheetHandle(borderColor: colors.borderStroke),
              const SizedBox(height: 12),
              _PrayerDateHeader(
                dateLabel: _effectiveDateStr,
                colors: colors,
                isDark: isDark,
                isSubmitting: _isSubmitting,
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.accent.withValues(alpha: isDark ? 0.2 : 0.12),
                    border: Border.all(color: colors.accent.withValues(alpha: 0.3), width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🕌', style: TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isTr ? '${widget.prayerName} Namazı' : '${widget.prayerName} Prayer',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colors.primaryText),
              ),
              const SizedBox(height: 8),
              Text(
                isTr
                    ? '${widget.prayerName} namazınızı kıldınız mı?'
                    : 'Have you performed your ${widget.prayerName} prayer?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: colors.secondaryTextAlt, height: 1.4),
              ),
              const SizedBox(height: 22),
              _PrayerQuestionActionsRow(
                isTr: isTr,
                isSubmitting: _isSubmitting,
                onNo: () => _handleAnswer(false),
                onYes: () => _handleAnswer(true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrayerDateHeader extends StatelessWidget {
  final String dateLabel;
  final AppThemeColors colors;
  final bool isDark;
  final bool isSubmitting;
  final VoidCallback onClose;

  const _PrayerDateHeader({
    required this.dateLabel,
    required this.colors,
    required this.isDark,
    required this.isSubmitting,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            dateLabel,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: colors.accent),
          ),
        ),
        const Spacer(),
        IconButton(
          icon: Icon(Icons.close_rounded, color: colors.secondaryText),
          onPressed: isSubmitting ? null : onClose,
        ),
      ],
    );
  }
}

class _PrayerQuestionActionsRow extends StatelessWidget {
  final bool isTr;
  final bool isSubmitting;
  final VoidCallback onNo;
  final VoidCallback onYes;

  const _PrayerQuestionActionsRow({
    required this.isTr,
    required this.isSubmitting,
    required this.onNo,
    required this.onYes,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: isSubmitting ? null : onNo,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFFF5252),
              side: const BorderSide(color: Color(0xFFFF5252), width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
              isTr ? 'Hayır, Kazaya Ekle' : 'No, Add to Kaza',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: isSubmitting ? null : onYes,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
              isTr ? 'Evet, Kıldım' : 'Yes, Prayed',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
