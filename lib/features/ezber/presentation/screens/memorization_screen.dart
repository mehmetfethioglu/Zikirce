import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../kuran/presentation/widgets/talim_page_selection_bottom_sheet.dart';
import '../../../kuran/presentation/widgets/talim_selection_bottom_sheet.dart';
import '../../../settings/presentation/screens/settings_hifz_page.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../providers/ezber_providers.dart';
import '../../providers/hifz_ui_prefs_provider.dart';
import '../widgets/hifz_talim_modes_sheet.dart';
import '../widgets/memorization_dialogs.dart';
import '../widgets/ottoman_hafizlik_tab_body.dart';
import 'hifz_digital_hoca_screen.dart';
import 'hifz_mistake_notebook_screen.dart';
import 'hifz_refik_circle_screen.dart';
import 'hifz_workshop_screen.dart';
import 'interactive_talim_screen.dart';
import 'kelime_takipli_dinleme_screen.dart';

class MemorizationScreen extends ConsumerStatefulWidget {
  const MemorizationScreen({super.key});

  @override
  ConsumerState<MemorizationScreen> createState() => _MemorizationScreenState();
}

class _MemorizationScreenState extends ConsumerState<MemorizationScreen> {
  int _manualSelectedPage = 582;
  bool _hasSyncedInitialPage = false;

  Future<void> _openKelimeTakipliDinleme() async {
    final result = await TalimSelectionBottomSheet.show(
      context,
      modeKey: 'KelimeTakip',
      modeTitle: 'Kelime Takipli Dinleme',
      modeIcon: '🎧',
      modeColor: const Color(0xFF0D9488),
      initialPage: _manualSelectedPage,
      isAudioSyncListening: true,
    );
    if (result != null && mounted) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => KelimeTakipliDinlemeScreen(
            targetType: result.type,
            targetId: result.id,
            startAyah: result.startAyah,
            endAyah: result.endAyah,
            customTitle: result.customTitle,
          ),
        ),
      );
    }
  }

  Future<void> _openWorkshop({int? pageNumber}) async {
    final targetPage = pageNumber ??
        await showModalBottomSheet<int>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => TalimPageSelectionBottomSheet(
            modeKey: 'Workshop',
            modeTitle: '4 Aşamalı Ezber Atölyesi',
            modeIcon: '🧠',
            modeColor: const Color(0xFF0D9488),
            initialPage: _manualSelectedPage,
          ),
        );
    if (targetPage != null && targetPage >= 1 && targetPage <= 604 && mounted) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => HifzWorkshopScreen(pageNumber: targetPage),
        ),
      );
    }
  }

  Future<void> _openDigitalHoca({int? pageNumber}) async {
    final targetPage = pageNumber ??
        await showModalBottomSheet<int>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => TalimPageSelectionBottomSheet(
            modeKey: 'DijitalHoca',
            modeTitle: 'Dijital Hoca (Sesli Arz)',
            modeIcon: '🧑‍🏫',
            modeColor: const Color(0xFF059669),
            initialPage: _manualSelectedPage,
          ),
        );
    if (targetPage != null && targetPage >= 1 && targetPage <= 604 && mounted) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => HifzDigitalHocaScreen(pageNumber: targetPage),
        ),
      );
    }
  }

  Future<void> _openTalimMode(String modeKey, {int? pageNumber}) async {
    final targetPage = pageNumber ??
        await showModalBottomSheet<int>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => TalimPageSelectionBottomSheet(
            modeKey: modeKey,
            modeTitle: _modeTitle(modeKey),
            modeIcon: _modeIcon(modeKey),
            modeColor: _modeColor(modeKey),
            initialPage: _manualSelectedPage,
          ),
        );
    if (targetPage != null && targetPage >= 1 && targetPage <= 604 && mounted) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => InteractiveTalimScreen(
            modeKey: modeKey,
            pageNumber: targetPage,
          ),
        ),
      );
    }
  }

  String _modeTitle(String modeKey) => switch (modeKey) {
        'Yazarak' || 'Bulmaca' => 'Kelime Bulmaca',
        'Bosluk' => 'Boşluk Doldurma',
        'Baglama' || 'Sonraki Ayet' => 'Sonraki Ayeti Bulma',
        _ => 'Seslendirme & Tilavet',
      };

  String _modeIcon(String modeKey) => switch (modeKey) {
        'Yazarak' || 'Bulmaca' => '🧩',
        'Bosluk' => '✍️',
        'Baglama' || 'Sonraki Ayet' => '🔗',
        _ => '🎙️',
      };

  Color _modeColor(String modeKey) => switch (modeKey) {
        'Yazarak' || 'Bulmaca' => const Color(0xFF10B981),
        'Bosluk' => const Color(0xFFF59E0B),
        'Baglama' || 'Sonraki Ayet' => const Color(0xFF0284C7),
        _ => const Color(0xFFA855F7),
      };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF121916) : const Color(0xFFF4F8F6);
    final cardBg = isDark ? const Color(0xFF1C2722) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA89888) : const Color(0xFF506861);
    final accentColor = isDark ? const Color(0xFF3EA388) : const Color(0xFF2D7D76);
    final borderStroke = isDark ? const Color(0xFF2C3C35) : const Color(0xFFDCE7E3);

    final queueAsync = ref.watch(hifzDailyQueueProvider);
    final uiPrefs = ref.watch(hifzUiPrefsProvider);
    final ezberNotifier = ref.read(ezberNotifierProvider);

    ref.listen<AsyncValue<HifzDailyQueue>>(hifzDailyQueueProvider, (_, next) {
      final q = next.valueOrNull;
      if (q != null && !_hasSyncedInitialPage && mounted) {
        _hasSyncedInitialPage = true;
        setState(() => _manualSelectedPage = q.hamPageId);
      }
    });

    void openCetvel(Map<int, HifzPageStatus> statuses) {
      MemorizationDialogs.showDersCetveli(
        context,
        statusesByPage: statuses,
        onStartTalim: (p) => _openTalimMode('Talim', pageNumber: p),
        onAddPageToPlan: (p) => ezberNotifier.addPageToPlan(p, null),
      );
    }

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Hafızlık ve Talim',
          style: TextStyle(
            fontSize: 18.5,
            fontWeight: FontWeight.bold,
            color: primaryText,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.grid_view_rounded, color: accentColor),
            tooltip: '604 Sayfa Ders Cetveli',
            onPressed: () =>
                openCetvel(queueAsync.valueOrNull?.statusesByPage ?? const {}),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: accentColor),
            tooltip: 'Hafızlık Ayarları',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsHifzPage()),
            ),
          ),
        ],
      ),
      body: OttomanHafizlikTabBody(
        queueAsync: queueAsync,
        isDark: isDark,
        cardBg: cardBg,
        borderStroke: borderStroke,
        primaryTextColor: primaryText,
        secondaryTextColor: secondaryText,
        accentColor: accentColor,
        manualSelectedPage: _manualSelectedPage,
        uiPrefs: uiPrefs,
        onOpenAudioListening: _openKelimeTakipliDinleme,
        onOpenWorkshop: (pageNum) => _openWorkshop(pageNumber: pageNum),
        onOpenDigitalHoca: (pageNum) => _openDigitalHoca(pageNumber: pageNum),
        onOpenTalimSheet: () => HifzTalimModesSheet.show(
          context,
          onSelectMode: (modeKey) => _openTalimMode(modeKey),
        ),
        onOpenMistakeNotebook: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const HifzMistakeNotebookScreen()),
        ),
        onOpenRefikCircle: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const HifzRefikCircleScreen()),
        ),
        onOpenMode: (modeKey, pageNum) => _openTalimMode(modeKey, pageNumber: pageNum),
        onPageChanged: (page) => setState(() => _manualSelectedPage = page),
        onRebalanceOverdue: () {
          final q = queueAsync.valueOrNull;
          if (q != null) ezberNotifier.rebalanceOverdueReviews(q.hasDuePages);
        },
        onOpenCetvel: openCetvel,
        onAddPage: () => MemorizationDialogs.showAddPage(
          context,
          ezberNotifier,
          initialPage: _manualSelectedPage,
        ),
      ),
    );
  }
}
