import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../domain/models/religious_calendar_models.dart';
import 'prayer_notification_settings_sheet.dart';
import 'religious_day_detail_sections.dart';

/// Dini gün veya kandil detayları, dua ve Zikirce aksiyon köprüleri alt sayfası.
class ReligiousDayDetailSheet extends StatelessWidget {
  final ReligiousDayEntry entry;

  const ReligiousDayDetailSheet({super.key, required this.entry});

  static Future<void> show(
    BuildContext context, {
    required ReligiousDayEntry entry,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReligiousDayDetailSheet(entry: entry),
    );
  }

  String _formatDate(DateTime d, bool isTr) {
    const tr = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    const en = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${isTr ? tr[d.month] : en[d.month]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ReligiousDayDetailHeader(
              emoji: entry.emoji,
              title: entry.title(isTr),
              dateLabel:
                  '${_formatDate(entry.date, isTr)} • ${entry.hijriLabel(isTr)}',
              colors: colors,
            ),
            const SizedBox(height: 14),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                children: [
                  ReligiousDayInfoSectionCard(
                    title: isTr ? 'Anlam ve Fazileti' : 'Significance & Virtue',
                    body: entry.virtue(isTr),
                    colors: colors,
                  ),
                  if (entry.arabicDua.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ReligiousDayDuaCard(
                      arabicDua: entry.arabicDua,
                      transliteration: entry.duaTransliteration,
                      meaning: entry.duaMeaning(isTr),
                      colors: colors,
                    ),
                  ],
                  if (entry.recommendedActs(isTr).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ReligiousDayActsCard(
                      isTr: isTr,
                      acts: entry.recommendedActs(isTr),
                      recommendedZikir: entry.recommendedZikir(isTr),
                      colors: colors,
                    ),
                  ],
                  const SizedBox(height: 16),
                  _DetailActionBar(entry: entry, isTr: isTr, colors: colors),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailActionBar extends StatelessWidget {
  final ReligiousDayEntry entry;
  final bool isTr;
  final AppThemeColors colors;

  const _DetailActionBar({
    required this.entry,
    required this.isTr,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ReligiousDayActionPillButton(
          icon: Icons.fingerprint_rounded,
          label: isTr ? 'Zikir Başlat' : 'Start Dhikr',
          filled: true,
          colors: colors,
          onTap: () {
            HapticService.selectionClick();
            Navigator.of(context).pop();
            GoRouter.maybeOf(context)?.go('/zikir');
          },
        ),
        ReligiousDayActionPillButton(
          icon: Icons.share_rounded,
          label: isTr ? 'Tebrik Paylaş' : 'Share Card',
          filled: false,
          colors: colors,
          onTap: () {
            HapticService.selectionClick();
            ZikirSharePreviewModal.show(
              context: context,
              zikirName: entry.greeting(isTr),
              arabicText: entry.arabicDua,
              virtue: entry.virtue(isTr),
              customSource: entry.hijriLabel(isTr),
              category: entry.title(isTr),
              initialTheme: ZikirShareThemeData.themeForGoalOrTask(
                category: entry.title(isTr),
              ),
              initialShowCounterStats: false,
            );
          },
        ),
        ReligiousDayActionPillButton(
          icon: Icons.notifications_active_outlined,
          label: isTr ? 'Hatırlatıcı' : 'Reminders',
          filled: false,
          colors: colors,
          onTap: () {
            HapticService.selectionClick();
            PrayerNotificationSettingsSheet.show(context);
          },
        ),
      ],
    );
  }
}
