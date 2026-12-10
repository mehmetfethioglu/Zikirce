import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../domain/hifz_mistake_entry.dart';
import '../../providers/hifz_ui_prefs_provider.dart';
import 'hifz_simple_home_cards.dart';
import 'hifz_study_actions_column.dart';
import 'memorization_free_and_sm2_tabs.dart';
import 'memorization_talim_grid.dart';

/// Sadeleştirilmiş Hafızlık ana görünümü: İlerleme şeridi, Bugünün Vazifesi ve 3 çalışma kartı.
class OttomanHafizlikTabBody extends StatelessWidget {
  final AsyncValue<HifzDailyQueue> queueAsync;
  final bool isDark;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final int manualSelectedPage;
  final HifzUiPrefs uiPrefs;
  final VoidCallback onOpenAudioListening;
  final ValueChanged<int?> onOpenWorkshop;
  final ValueChanged<int?> onOpenDigitalHoca;
  final VoidCallback onOpenTalimSheet;
  final VoidCallback onOpenMistakeNotebook;
  final VoidCallback? onOpenRefikCircle;
  final void Function(String modeKey, int? pageNumber) onOpenMode;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onRebalanceOverdue;
  final ValueChanged<Map<int, HifzPageStatus>> onOpenCetvel;
  final VoidCallback onAddPage;

  const OttomanHafizlikTabBody({
    super.key,
    required this.queueAsync,
    required this.isDark,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.manualSelectedPage,
    this.uiPrefs = const HifzUiPrefs(),
    required this.onOpenAudioListening,
    required this.onOpenWorkshop,
    required this.onOpenDigitalHoca,
    required this.onOpenTalimSheet,
    required this.onOpenMistakeNotebook,
    this.onOpenRefikCircle,
    required this.onOpenMode,
    required this.onPageChanged,
    required this.onRebalanceOverdue,
    required this.onOpenCetvel,
    required this.onAddPage,
  });

  @override
  Widget build(BuildContext context) {
    return queueAsync.when(
      data: (queue) {
        final mistakeCount = HifzMistakeAnalyzer.extractEntries(queue).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            HifzCompactProgressStrip(
              hamCount: queue.hamCount,
              pismisCount: queue.pismisCount,
              hasCount: queue.hasCount,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              accentColor: accentColor,
              onOpenCetvel: () => onOpenCetvel(queue.statusesByPage),
            ),
            const SizedBox(height: 14),
            HifzTodayVazifeHeroCard(
              queue: queue,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              accentColor: accentColor,
              isDark: isDark,
              onStartWorkshop: (page) => onOpenWorkshop(page),
              onStartReview: (mode, page) => onOpenMode(mode, page),
              onStartDigitalHoca: (page) => onOpenDigitalHoca(page),
              onRebalanceOverdue: onRebalanceOverdue,
            ),
            const SizedBox(height: 14),
            HifzStudyActionsColumn(
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              accentColor: accentColor,
              mistakeCount: mistakeCount,
              onOpenAudioListening: onOpenAudioListening,
              onOpenTalimSheet: onOpenTalimSheet,
              onOpenMistakeNotebook: onOpenMistakeNotebook,
            ),
            if (uiPrefs.showRefikOnHome && onOpenRefikCircle != null) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: onOpenRefikCircle,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  side: BorderSide(color: accentColor.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(Icons.group_outlined, color: accentColor, size: 19),
                label: Text(
                  '🤝 Refik Halkası',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: primaryTextColor,
                  ),
                ),
              ),
            ],
            if (uiPrefs.showFreePagePicker) ...[
              const SizedBox(height: 14),
              MemorizationFreePageLauncherCard(
                manualSelectedPage: manualSelectedPage,
                cardBg: cardBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                accentColor: accentColor,
                onPageChanged: onPageChanged,
                onStartTalim: () => onOpenMode('Talim', manualSelectedPage),
              ),
            ],
            if (uiPrefs.showFsrsList) ...[
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'FSRS Tekrar Listesi',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: primaryTextColor,
                  ),
                ),
              ),
              MemorizationSm2Tab(
                queueAsync: queueAsync,
                cardBg: cardBg,
                borderStroke: borderStroke,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
                accentColor: accentColor,
                onAddPage: onAddPage,
                onPracticePage: (pageId) => onOpenMode('Talim', pageId),
                onRebalanceOverdue: onRebalanceOverdue,
                shrinkWrap: true,
              ),
            ],
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Hata: $err')),
    );
  }
}
