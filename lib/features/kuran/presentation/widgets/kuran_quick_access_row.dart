import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../hatim/providers/hatim_providers.dart';
import '../../providers/quick_access_cards_provider.dart';
import 'kuran_mukabele_dialogs.dart';
import 'kuran_quick_access_entries.dart';
import 'quick_access_card_wrapper.dart';
import 'quick_access_management_sheet.dart';

class KuranQuickAccessSection extends ConsumerWidget {
  final AsyncValue<Hatim?> activeMukabeleAsync;
  final AsyncValue<List<Hatim>> hatimsAsync;
  final HatimStats? hatimStats;
  final SurahStreaksData streaks;
  final DynamicSurahInfo dynamicSurah;
  final Color primaryTextColor;
  final Color accentGreen;
  final QuickAccessMushafCallback onOpenMushaf;
  final MukabeleOpenCallback onOpenMukabele;
  final VoidCallback onShowQuickSurahSheet;
  final VoidCallback onShowCreateHatimDialog;

  const KuranQuickAccessSection({
    super.key,
    required this.activeMukabeleAsync,
    required this.hatimsAsync,
    required this.hatimStats,
    required this.streaks,
    required this.dynamicSurah,
    required this.primaryTextColor,
    required this.accentGreen,
    required this.onOpenMushaf,
    required this.onOpenMukabele,
    required this.onShowQuickSurahSheet,
    required this.onShowCreateHatimDialog,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardState = ref.watch(quickAccessCardsProvider);
    final customBadges = ref.watch(customBadgesProvider).valueOrNull ?? [];
    final activeMukabele = activeMukabeleAsync.valueOrNull;
    final entries = <QuickCardEntry>[
      resolveMukabeleQuickEntry(
        context: context,
        ref: ref,
        mukabele: activeMukabele,
        hatimStats: hatimStats,
        onOpenMukabele: onOpenMukabele,
      ),
      ...resolveHatimQuickEntries(
        context: context,
        hatims: hatimsAsync.valueOrNull ?? [],
        hatimStats: hatimStats,
        accentGreen: accentGreen,
        onOpenMushaf: onOpenMushaf,
        onShowCreateHatimDialog: onShowCreateHatimDialog,
        excludeHatimId: activeMukabele?.id,
      ),
      ...resolveSpecialAndStreakQuickEntries(
        context: context,
        dynamicSurah: dynamicSurah,
        streaks: streaks,
        customBadges: customBadges,
        onOpenMushaf: onOpenMushaf,
        onShowQuickSurahSheet: onShowQuickSurahSheet,
        onShowCreateHatimDialog: onShowCreateHatimDialog,
      ),
    ];

    final visible = entries.where((e) => !cardState.isHidden(e.id)).toList();
    final sorted = [
      ...visible.where((e) => cardState.isPinned(e.id)),
      ...visible.where((e) => !cardState.isPinned(e.id)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _QuickAccessHeaderRow(
          primaryTextColor: primaryTextColor,
          accentGreen: accentGreen,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 165,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: sorted.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (ctx, idx) {
              if (idx == sorted.length) {
                return QuickAccessCardWrapper.buildEndManageTile(ctx);
              }
              final e = sorted[idx];
              return QuickAccessCardWrapper(
                cardId: e.id,
                cardTitle: e.title,
                cardIcon: e.icon,
                isHatim: e.isHatim,
                hatimId: e.hatimId,
                child: e.widget,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _QuickAccessHeaderRow extends StatelessWidget {
  final Color primaryTextColor;
  final Color accentGreen;

  const _QuickAccessHeaderRow({
    required this.primaryTextColor,
    required this.accentGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          context.l10n.quranPageQuickAccessAndHatims,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: primaryTextColor,
          ),
        ),
        InkWell(
          onTap: () => QuickAccessManagementSheet.show(context),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Yönet',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: accentGreen,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.tune_rounded, size: 14, color: accentGreen),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
