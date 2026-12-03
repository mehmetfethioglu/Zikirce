import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../ezber/presentation/screens/kelime_takipli_dinleme_screen.dart';
import '../../../gamification/models/badge_models.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../hatim/presentation/widgets/hatim_duasi_modal.dart';
import '../../../hatim/providers/hatim_providers.dart';
import 'kuran_dynamic_surah_card.dart';
import 'kuran_empty_hatim_card.dart';
import 'kuran_hatim_cards.dart';
import 'kuran_hatim_duasi_and_shortcut_cards.dart';
import 'kuran_mukabele_cards.dart';
import 'kuran_mukabele_dialogs.dart';
import 'kuran_streak_cards.dart';
import 'quran_quick_access_bottom_sheets.dart';

typedef QuickAccessMushafCallback = void Function(
  int page, {
  Hatim? activeHatim,
  SureItem? targetSurah,
  String? streakKey,
});

typedef QuickCardEntry = ({
  String id,
  String title,
  String icon,
  bool isHatim,
  String? hatimId,
  Widget widget,
});

bool isMukabeleHatim(Hatim hatim) =>
    hatim.id.startsWith('mukabele_') ||
    hatim.title.toLowerCase().contains('mukabele');

QuickCardEntry resolveMukabeleQuickEntry({
  required BuildContext context,
  required WidgetRef ref,
  required Hatim? mukabele,
  required HatimStats? hatimStats,
  required MukabeleOpenCallback onOpenMukabele,
}) {
  final mukabeleTotal =
      (mukabele != null && mukabele.totalPages > 0) ? mukabele.totalPages : 605;
  if (mukabele == null ||
      mukabele.isCompleted ||
      mukabele.completedPages >= mukabeleTotal) {
    return (
      id: 'mukabele_hatim',
      title: 'Mukabele Başlat',
      icon: '🕌',
      isHatim: false,
      hatimId: null,
      widget: EmptyMukabeleCard(
        onStartTap: () => showStartMukabeleDialog(
          context: context,
          ref: ref,
          onOpenMukabele: onOpenMukabele,
        ),
      ),
    );
  }
  final total = mukabele.totalPages > 0 ? mukabele.totalPages : 605;
  final page = mukabele.completedPages < total ? mukabele.completedPages + 1 : total;
  final pct = ((mukabele.completedPages / total.toDouble()) * 100).clamp(0, 100).toInt();
  final today = hatimStats?.todayPagesByHatim[mukabele.id] ?? 0;
  final last = hatimStats?.lastReadByHatim[mukabele.id];
  return (
    id: 'mukabele_hatim',
    title: 'Mukabele: ${mukabele.title}',
    icon: '🕌',
    isHatim: true,
    hatimId: mukabele.id,
    widget: ActiveMukabeleCard(
      title: mukabele.title,
      currentPage: page,
      progressPercent: pct,
      todayPages: today,
      lastReadDate: last,
      onDetailTap: () => HatimDetailBottomSheet.show(
        context: context,
        hatim: mukabele,
        currentPage: page,
        progressPercent: pct,
        todayPages: today,
        lastReadDate: last,
        isMukabele: true,
        accentColor: const Color(0xFFD4AF37),
        onContinue: () => onOpenMukabele(activeHatim: mukabele, initialPage: page),
      ),
      onContinueTap: () => onOpenMukabele(activeHatim: mukabele, initialPage: page),
    ),
  );
}

List<QuickCardEntry> resolveHatimQuickEntries({
  required BuildContext context,
  required List<Hatim> hatims,
  required HatimStats? hatimStats,
  required Color accentGreen,
  required QuickAccessMushafCallback onOpenMushaf,
  required VoidCallback onShowCreateHatimDialog,
  String? excludeHatimId,
}) {
  final active = hatims.where((h) {
    final total = h.totalPages > 0 ? h.totalPages : 605;
    if (h.isCompleted || h.completedPages >= total) return false;
    if (isMukabeleHatim(h)) return false;
    if (excludeHatimId != null && h.id == excludeHatimId) return false;
    return true;
  }).toList();
  if (active.isEmpty) {
    return [
      (
        id: 'hatim_empty',
        title: 'Yeni Hatim Başlat',
        icon: '👤',
        isHatim: false,
        hatimId: null,
        widget: EmptyHatimCard(onCreateTap: onShowCreateHatimDialog),
      ),
    ];
  }
  return active.map((h) {
    final total = h.totalPages > 0 ? h.totalPages : 605;
    final page = h.completedPages < total ? h.completedPages + 1 : total;
    final pct = ((h.completedPages / total.toDouble()) * 100).clamp(0, 100).toInt();
    final today = hatimStats?.todayPagesByHatim[h.id] ?? 0;
    final last = hatimStats?.lastReadByHatim[h.id];
    return (
      id: 'hatim_${h.id}',
      title: h.title,
      icon: '👤',
      isHatim: true,
      hatimId: h.id,
      widget: ActiveHatimCard(
        hatim: h,
        title: h.title,
        currentPage: page,
        progressPercent: pct,
        todayPages: today,
        lastReadDate: last,
        accentColor: accentGreen,
        onDetailTap: () => HatimDetailBottomSheet.show(
          context: context,
          hatim: h,
          currentPage: page,
          progressPercent: pct,
          todayPages: today,
          lastReadDate: last,
          isMukabele: false,
          accentColor: accentGreen,
          onContinue: () => onOpenMushaf(page, activeHatim: h),
        ),
        onContinueTap: () => onOpenMushaf(page, activeHatim: h),
      ),
    );
  }).toList();
}

List<QuickCardEntry> resolveSpecialAndStreakQuickEntries({
  required BuildContext context,
  required DynamicSurahInfo dynamicSurah,
  required SurahStreaksData streaks,
  required List<CustomQuranBadge> customBadges,
  required QuickAccessMushafCallback onOpenMushaf,
  required VoidCallback onShowQuickSurahSheet,
  required VoidCallback onShowCreateHatimDialog,
}) {
  final specs = [
    ('waqiah', 'Vâkıa', '🌿', 'Rızık ve Bereket', [const Color(0xFF0F766E), const Color(0xFF064E3B)], streaks.waqiahReadCount, streaks.waqiahStreak, 534, 56),
    ('mulk', 'Mülk', '🌌', 'Kabir Aydınlığı', [const Color(0xFF312E81), const Color(0xFF1E1B4B)], streaks.mulkReadCount, streaks.mulkStreak, 562, 67),
    ('naba', 'Nebe', '🌅', 'Kıyamet Haberi', [const Color(0xFF7C2D12), const Color(0xFF451A03)], streaks.nabaReadCount, streaks.nabaStreak, 582, 78),
    ('yasin', 'Yâsîn', '💚', 'Kalbin Nuru', [const Color(0xFF047857), const Color(0xFF064E3B)], streaks.yasinReadCount, streaks.yasinStreak, 440, 36),
    ('fetih', 'Fetih', '🗡️', 'Manevi Zafer', [const Color(0xFFBE185D), const Color(0xFF831843)], streaks.fetihReadCount, streaks.fetihStreak, 511, 48),
    ('rahman', 'Rahmân', '🌸', 'Nimet Şükrü', [const Color(0xFF7E22CE), const Color(0xFF581C87)], streaks.rahmanReadCount, streaks.rahmanStreak, 531, 55),
    ('kehf', 'Kehf', '⛰️', 'Cuma Nuru', [const Color(0xFF78350F), const Color(0xFF451A03)], streaks.kehfReadCount, streaks.kehfStreak, 293, 18),
  ];
  return [
    (
      id: 'card_hatim_duasi',
      title: 'Matbû Kur’ân Hatim Duası',
      icon: '🤲',
      isHatim: false,
      hatimId: null,
      widget: HatimDuasiQuickCard(onTap: () => HatimDuasiModal.show(context)),
    ),
    (
      id: 'card_dynamic_surah',
      title: dynamicSurah.title,
      icon: dynamicSurah.icon,
      isHatim: false,
      hatimId: null,
      widget: DynamicSurahCard(
        info: dynamicSurah,
        onDetailTap: () => DynamicSurahDetailBottomSheet.show(
          context: context,
          info: dynamicSurah,
          onRead: () => onOpenMushaf(
            dynamicSurah.startPage,
            targetSurah: SurahDataProvider.getSurahById(dynamicSurah.surahId),
          ),
          onListen: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (_) => KelimeTakipliDinlemeScreen(
                targetType: TalimTargetType.surah,
                targetId: dynamicSurah.surahId,
                customTitle: dynamicSurah.title,
              ),
            ),
          ),
        ),
        onReadTap: () => onOpenMushaf(
          dynamicSurah.startPage,
          targetSurah: SurahDataProvider.getSurahById(dynamicSurah.surahId),
        ),
        onAllSurahsTap: onShowQuickSurahSheet,
      ),
    ),
    (
      id: 'card_shortcut',
      title: 'Hızlı Kısayol Kartı',
      icon: '✨',
      isHatim: false,
      hatimId: null,
      widget: KuranShortcutCard(onTap: onShowCreateHatimDialog),
    ),
    for (final s in specs)
      (
        id: 'card_streak_${s.$1}',
        title: '${s.$2} 40 Okuma',
        icon: s.$3,
        isHatim: false,
        hatimId: null,
        widget: KuranStreakCard(
          title: s.$2,
          subtitle: s.$7 > 1 ? '🔥 ${s.$7} Günlük Seri' : '40 Okuma Hedefi',
          icon: s.$3,
          badgeText: s.$4,
          bgGradient: s.$5,
          readCount: s.$6,
          streakDays: s.$7,
          startPage: s.$8,
          surahId: s.$9,
          streakKey: s.$1,
          onOpenMushaf: (p, {targetSurah, streakKey}) =>
              onOpenMushaf(p, targetSurah: targetSurah, streakKey: streakKey),
        ),
      ),
    for (final b in customBadges)
      (
        id: 'custom_badge_${b.id}',
        title: b.title,
        icon: b.iconEmoji,
        isHatim: false,
        hatimId: null,
        widget: CustomBadgeStreakCard(
          badge: b,
          onOpenMushaf: (p, {targetSurah, streakKey}) =>
              onOpenMushaf(p, targetSurah: targetSurah, streakKey: streakKey),
        ),
      ),
  ];
}
