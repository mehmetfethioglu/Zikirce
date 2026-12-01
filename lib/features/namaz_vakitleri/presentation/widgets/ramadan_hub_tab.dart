import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/religious_calendar_models.dart';
import '../../providers/ramadan_providers.dart';
import '../../providers/spiritual_calendar_providers.dart';
import 'ramadan_checklist_card.dart';
import 'ramadan_companion_cards.dart';
import 'ramadan_imsakiye_sheet.dart';
import 'ramadan_live_countdown_card.dart';

/// Ramazan kokpiti: Canlı iftar/sahur sayacı, oruç->kaza köprüsü, teravih, mukabele, son 10 gün ve fitre.
class RamadanHubTab extends ConsumerStatefulWidget {
  const RamadanHubTab({super.key});

  @override
  ConsumerState<RamadanHubTab> createState() => _RamadanHubTabState();
}

class _RamadanHubTabState extends ConsumerState<RamadanHubTab> {
  bool _showIftarDua = false;

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  void _showTeravihGuide(BuildContext context, bool isTr) {
    final colors = context.colors;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.cardBackground,
        title: Text(
          isTr ? 'Teravih Namazı Rehberi' : 'Tarawih Prayer Guide',
          style: TextStyle(
            color: colors.primaryText,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          isTr
              ? 'Teravih namazı yatsı namazının ardından vitirden önce 20 rekât (ikişer veya dörder rekât selam ile) kılınan müekked sünnettir. Her dört rekât arasında salavat ve tesbihat ile dinlenilir.'
              : 'Tarawih is a confirmed Sunnah prayed after Isha and before Witr (typically in sets of 2 rakahs up to 20 rakahs) with brief dhikr and salawat between sets.',
          style: TextStyle(color: colors.secondaryTextAlt, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isTr ? 'Kapat' : 'Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final status = ref.watch(
      spiritualCalendarOverviewProvider.select((o) => o.ramadanStatus),
    );
    final countdown = ref.watch(ramadanCountdownProvider);
    final prefs = ref.watch(spiritualSeasonProvider);
    final notifier = ref.read(spiritualSeasonProvider.notifier);

    final todayKey = _todayKey();
    final todayLog =
        prefs.ramadanLogs[todayKey] ?? RamadanDayLog(dateStr: todayKey);
    final mukabeleCuz = status.isActive ? status.currentDay.clamp(1, 30) : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RamadanLiveCountdownCard(
          status: status,
          countdown: countdown,
          isTr: isTr,
          colors: colors,
          onOpenImsakiye: () => RamadanImsakiyeSheet.show(context),
        ),
        const SizedBox(height: 12),
        RamadanDailyChecklistCard(
          log: todayLog,
          mukabeleCuz: mukabeleCuz,
          showIftarDua: _showIftarDua,
          isTr: isTr,
          colors: colors,
          onSelectFastStatus: (nextStatus) async {
            HapticService.selectionClick();
            final wasExcused = todayLog.fastStatus == RamadanFastStatus.excused;
            await notifier.setRamadanFastStatus(todayKey, nextStatus);
            if (!context.mounted) return;
            if (!wasExcused && nextStatus == RamadanFastStatus.excused) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isTr
                        ? 'Oruç kazasına +1 gün eklendi.'
                        : 'Added +1 day to missed fasting debt.',
                  ),
                ),
              );
            }
          },
          onToggleTeravih: () {
            HapticService.selectionClick();
            notifier.toggleRamadanTeravih(todayKey);
          },
          onShowTeravihGuide: () => _showTeravihGuide(context, isTr),
          onToggleMukabele: () {
            HapticService.selectionClick();
            notifier.toggleRamadanMukabele(todayKey);
          },
          onOpenMukabele: () {
            HapticService.selectionClick();
            GoRouter.maybeOf(context)?.push('/mukabele');
          },
          onToggleIftarDua: () => setState(() => _showIftarDua = !_showIftarDua),
        ),
        const SizedBox(height: 12),
        RamadanLastTenNightsCard(status: status, isTr: isTr, colors: colors),
        const SizedBox(height: 12),
        FitreCalculatorCard(
          personCount: prefs.fitrePersonCount,
          dailyAmount: prefs.fitreDailyAmount,
          isTr: isTr,
          colors: colors,
          onChangedPersons: (p) => notifier.updateFitre(personCount: p),
          onChangedAmount: (a) => notifier.updateFitre(dailyAmount: a),
        ),
      ],
    );
  }
}
