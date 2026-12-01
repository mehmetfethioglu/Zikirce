import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/irfan_models.dart';
import '../../providers/irfan_providers.dart';
import '../widgets/irfan_meydani_header_widgets.dart';
import '../widgets/irfan_meydani_sections.dart';
import '../widgets/irfan_session_entry_sheet.dart';

/// İrfan Meydanı Ana Ekranı: Akademi (Günün 5 Sorusu + SM-2 + Konu Haritası) & 32 Farz İlmihal.
class IrfanMeydaniScreen extends ConsumerStatefulWidget {
  final String? initialTab;
  final int? initialFarzId;

  const IrfanMeydaniScreen({
    super.key,
    this.initialTab,
    this.initialFarzId,
  });

  @override
  ConsumerState<IrfanMeydaniScreen> createState() => _IrfanMeydaniScreenState();
}

class _IrfanMeydaniScreenState extends ConsumerState<IrfanMeydaniScreen> {
  late int _selectedTabIndex;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = _resolveInitialTab(
      widget.initialTab,
      widget.initialFarzId,
    );
  }

  @override
  void didUpdateWidget(covariant IrfanMeydaniScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab ||
        oldWidget.initialFarzId != widget.initialFarzId) {
      setState(() {
        _selectedTabIndex = _resolveInitialTab(
          widget.initialTab,
          widget.initialFarzId,
        );
      });
    }
  }

  int _resolveInitialTab(String? tab, int? farzId) =>
      (tab == 'library' || farzId != null) ? 1 : 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _launchDailyFive() async {
    final sessionId = ref.read(activeSessionProvider).id;
    final repo = ref.read(irfanRepositoryProvider);
    final isDailyCompleted = await repo.isDailyCompletedToday(sessionId: sessionId);
    if (!mounted) return;

    if (isDailyCompleted) {
      final isTr = context.l10n.isTurkish;
      final choice = await IrfanSessionEntrySheet.show(
        context,
        title: isTr ? 'Ekstra Günlük Halka' : 'Extra Daily Round',
        subtitle: isTr
            ? 'Bugünkü ücretsiz hak kullanıldı • Yeni 5 soru'
            : 'Free daily round completed • 5 fresh questions',
        diamondCost: IrfanEconomyConfig.extraDailyOrSm2DiamondCost,
      );
      if (choice == null || !mounted) return;
    }

    final started =
        await ref.read(irfanQuizNotifierProvider.notifier).startDailyFive();
    if (!mounted) return;
    if (!started) {
      _showInsufficientBalanceSnackBar();
      return;
    }
    context.push('/irfan/quiz');
  }

  Future<void> _launchSm2Review() async {
    final sessionId = ref.read(activeSessionProvider).id;
    final repo = ref.read(irfanRepositoryProvider);
    final freeUsedToday = await repo.isSm2FreeUsedToday(sessionId: sessionId);
    if (!mounted) return;

    if (freeUsedToday) {
      final isTr = context.l10n.isTurkish;
      final choice = await IrfanSessionEntrySheet.show(
        context,
        title: isTr ? 'Ekstra Hafıza Tekrarı' : 'Extra Memory Review',
        subtitle: isTr
            ? 'Bugünkü ücretsiz SM-2 tekrar hakkı kullanıldı'
            : 'Free daily SM-2 review used today',
        diamondCost: IrfanEconomyConfig.extraDailyOrSm2DiamondCost,
      );
      if (choice == null || !mounted) return;
    }

    final started =
        await ref.read(irfanQuizNotifierProvider.notifier).startSm2Review();
    if (!mounted) return;
    if (!started) {
      _showInsufficientBalanceSnackBar();
      return;
    }
    context.push('/irfan/quiz');
  }

  Future<void> _launchTopicTier(
    IrfanTopic topic,
    IrfanTier tier, {
    int? farzId,
  }) async {
    final isTr = context.l10n.isTurkish;
    final choice = await IrfanSessionEntrySheet.show(
      context,
      title: topic.label(isTr),
      subtitle: farzId != null
          ? (isTr
              ? '${tier.label(isTr)} • Farz #$farzId Odaklı'
              : '${tier.label(isTr)} • Farz #$farzId Focus')
          : (isTr
              ? '${tier.label(isTr)} Kademesi İlim Halkası'
              : '${tier.label(isTr)} Tier Study Circle'),
      goldCost: IrfanEconomyConfig.goldEntryCostForTier(tier),
      diamondCost: tier == IrfanTier.irfan
          ? IrfanEconomyConfig.irfanTierDiamondEntryCost
          : null,
    );
    if (choice == null || !mounted) return;

    final started =
        await ref.read(irfanQuizNotifierProvider.notifier).startTopicQuiz(
              topic,
              tier,
              farzId: farzId,
              useDiamonds: choice == IrfanEntryPaymentChoice.diamonds,
            );
    if (!mounted) return;
    if (!started) {
      _showInsufficientBalanceSnackBar();
      return;
    }
    context.push('/irfan/quiz');
  }

  Future<void> _launchFarzQuiz(int farzId) => _launchTopicTier(
        IrfanTopic.ilmihal32Farz,
        IrfanTier.baslangic,
        farzId: farzId,
      );

  void _showInsufficientBalanceSnackBar() {
    HapticService.error();
    final isTr = context.l10n.isTurkish;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isTr
              ? 'Bu oturum için yeterli Altın veya Elmas bakiyesi yok.'
              : 'Insufficient Gold or Diamond balance for this session.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _selectTab(int index) {
    if (_selectedTabIndex == index) return;
    HapticService.selectionClick();
    setState(() => _selectedTabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final layout = FoldableLayoutInfo.of(context);
    final horizontalPad = layout.isNarrowCoverScreen ? 14.0 : 20.0;
    final bottomPad = layout.useNavigationRail ? 28.0 : 112.0;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: SafeArea(
        bottom: false,
        child: ListView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(horizontalPad, 14, horizontalPad, bottomPad),
          children: [
            const IrfanHeaderBar(),
            const SizedBox(height: 16),
            IrfanSegmentedTabs(
              selectedIndex: _selectedTabIndex,
              onSelectTab: _selectTab,
            ),
            const SizedBox(height: 18),
            if (_selectedTabIndex == 0)
              IrfanAcademySection(
                onStartDaily: _launchDailyFive,
                onStartSm2: _launchSm2Review,
                onSelectTopicTier: _launchTopicTier,
                onOpenLibraryTab: () => _selectTab(1),
              )
            else
              IrfanLibrarySection(
                initialFarzId: widget.initialFarzId,
                onStartQuizForFarz: _launchFarzQuiz,
              ),
          ],
        ),
      ),
    );
  }
}
