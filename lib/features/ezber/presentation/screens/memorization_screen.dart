import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../kuran/presentation/widgets/talim_page_selection_bottom_sheet.dart';
import '../../../kuran/presentation/widgets/talim_selection_bottom_sheet.dart';
import '../../providers/ezber_providers.dart';
import '../widgets/memorization_dialogs.dart';
import '../widgets/memorization_free_and_sm2_tabs.dart';
import '../widgets/memorization_stats_and_vazife.dart';
import '../widgets/memorization_talim_grid.dart';
import 'interactive_talim_screen.dart';
import 'kelime_takipli_dinleme_screen.dart';

class MemorizationScreen extends ConsumerStatefulWidget {
  const MemorizationScreen({super.key});

  @override
  ConsumerState<MemorizationScreen> createState() => _MemorizationScreenState();
}

class _MemorizationScreenState extends ConsumerState<MemorizationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _manualSelectedPage = 20;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 2);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
    final primaryText =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryText =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);
    final accentColor =
        isDark ? const Color(0xFF3EA388) : const Color(0xFF2D7D76);
    final borderStroke =
        isDark ? const Color(0xFF2C3C35) : const Color(0xFFDCE7E3);

    final plansAsync = ref.watch(memorizationPlansStreamProvider);
    final ezberNotifier = ref.read(ezberNotifierProvider);

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Hafızlık ve Talim Merkezi',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: primaryText,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_rounded, color: accentColor, size: 28),
            tooltip: 'Ezber Sayfası Ekle',
            onPressed: () => MemorizationDialogs.showAddPage(
              context,
              ezberNotifier,
              initialPage: _manualSelectedPage,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: accentColor,
          unselectedLabelColor: secondaryText,
          indicatorColor: accentColor,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
          tabs: const [
            Tab(text: 'Serbest Okuma'),
            Tab(text: 'SM-2 Aralıklı Tekrar'),
            Tab(text: 'Osmanlı Hafızlık & Talim'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          MemorizationFreeReadingTab(
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryText,
            secondaryTextColor: secondaryText,
            accentColor: accentColor,
          ),
          MemorizationSm2Tab(
            plansAsync: plansAsync,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryText,
            secondaryTextColor: secondaryText,
            accentColor: accentColor,
            onAddPage: () => MemorizationDialogs.showAddPage(
              context,
              ezberNotifier,
              initialPage: _manualSelectedPage,
            ),
            onPracticePage: (pageId) =>
                _openTalimMode('Talim', pageNumber: pageId),
          ),
          _OttomanHafizlikTabBody(
            plansAsync: plansAsync,
            isDark: isDark,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryText,
            secondaryTextColor: secondaryText,
            accentColor: accentColor,
            manualSelectedPage: _manualSelectedPage,
            onOpenAudioListening: _openKelimeTakipliDinleme,
            onOpenMode: (modeKey, pageNum) =>
                _openTalimMode(modeKey, pageNumber: pageNum),
            onPageChanged: (page) => setState(() => _manualSelectedPage = page),
          ),
        ],
      ),
    );
  }
}

class _OttomanHafizlikTabBody extends StatelessWidget {
  final AsyncValue<dynamic> plansAsync;
  final bool isDark;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final int manualSelectedPage;
  final VoidCallback onOpenAudioListening;
  final void Function(String modeKey, int? pageNumber) onOpenMode;
  final ValueChanged<int> onPageChanged;

  const _OttomanHafizlikTabBody({
    required this.plansAsync,
    required this.isDark,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.manualSelectedPage,
    required this.onOpenAudioListening,
    required this.onOpenMode,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return plansAsync.when(
      data: (plans) {
        final typedPlans = List.of(plans).cast<dynamic>();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            MemorizationStatsPillsRow(
              hamCount: typedPlans.where((p) => p.state == 1).length,
              pismisCount: typedPlans.where((p) => p.state == 2).length,
              hasCount: typedPlans.where((p) => p.state >= 3).length,
              isDark: isDark,
            ),
            const SizedBox(height: 16),
            MemorizationMuderrisBanner(
              isDark: isDark,
              borderStroke: borderStroke,
              accentColor: accentColor,
              primaryTextColor: primaryTextColor,
            ),
            const SizedBox(height: 16),
            MemorizationDailyVazifeCard(
              manualSelectedPage: manualSelectedPage,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              onStartMode: (mode, page) => onOpenMode(mode, page),
            ),
            const SizedBox(height: 20),
            MemorizationTalimGridSection(
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryTextColor,
              secondaryText: secondaryTextColor,
              onOpenAudioListening: onOpenAudioListening,
              onOpenMode: (mode) => onOpenMode(mode, null),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark
                    ? const Color(0xFF004D40)
                    : const Color(0xFFE0F2F1),
                foregroundColor: accentColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.grid_view_rounded),
              label: const Text(
                '📊 30x20 Geleneksel Ders Cetveli (Grid Harita)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
              onPressed: () =>
                  MemorizationDialogs.showDersCetveli(context, plans),
            ),
            const SizedBox(height: 16),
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
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Hata: $err')),
    );
  }
}
