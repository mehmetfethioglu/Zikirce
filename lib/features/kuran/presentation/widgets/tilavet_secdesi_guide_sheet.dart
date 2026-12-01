import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/tilavet_secdesi_provider.dart';
import 'tilavet_secdesi_debt_bar.dart';
import 'tilavet_secdesi_guide_tabs.dart';
import 'tilavet_secdesi_info_tab.dart';
import 'tilavet_secdesi_verses_tab.dart';

class TilavetSecdesiGuideSheet extends ConsumerStatefulWidget {
  final TilavetSecdeItem? initialSecdeItem;
  final void Function(int page)? onNavigateToPage;

  const TilavetSecdesiGuideSheet({
    super.key,
    this.initialSecdeItem,
    this.onNavigateToPage,
  });

  static Future<void> show(
    BuildContext context, {
    TilavetSecdeItem? initialSecdeItem,
    void Function(int page)? onNavigateToPage,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TilavetSecdesiGuideSheet(
        initialSecdeItem: initialSecdeItem,
        onNavigateToPage: onNavigateToPage,
      ),
    );
  }

  @override
  ConsumerState<TilavetSecdesiGuideSheet> createState() =>
      _TilavetSecdesiGuideSheetState();
}

class _TilavetSecdesiGuideSheetState
    extends ConsumerState<TilavetSecdesiGuideSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    if (widget.initialSecdeItem != null) {
      _tabController.index = 0;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final debt = ref.watch(tilavetSecdesiDebtProvider);
    final sheetBg = isDark ? const Color(0xFF181B20) : const Color(0xFFF9FBF9);
    final cardBg = isDark ? const Color(0xFF22262E) : Colors.white;
    final primaryText =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryText =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);
    final goldAccent =
        isDark ? const Color(0xFFFFD56B) : const Color(0xFFB57D15);
    final emeraldGreen =
        isDark ? const Color(0xFF34D399) : const Color(0xFF0F766E);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 25,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            TilavetSecdesiHeader(
              initialSecdeItem: widget.initialSecdeItem,
              emeraldGreen: emeraldGreen,
              primaryTextColor: primaryText,
              secondaryTextColor: secondaryText,
              goldAccent: goldAccent,
              onClose: () => Navigator.of(context).pop(),
            ),
            if (widget.initialSecdeItem != null)
              TilavetActiveSecdeAlert(
                page: widget.initialSecdeItem!.page,
                isDark: isDark,
                emeraldGreen: emeraldGreen,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF22262E)
                      : const Color(0xFFE7ECE8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: emeraldGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: secondaryText,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  tabs: const [
                    Tab(text: 'Nasıl Yapılır?'),
                    Tab(text: 'Nedir & Hükmü?'),
                    Tab(text: '14 Secde Âyeti'),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  TilavetHowToTab(
                    isDark: isDark,
                    cardBg: cardBg,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    goldAccent: goldAccent,
                    emeraldGreen: emeraldGreen,
                  ),
                  TilavetWhatIsTab(
                    isDark: isDark,
                    cardBg: cardBg,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    goldAccent: goldAccent,
                  ),
                  TilavetVersesListTab(
                    initialSecdeItem: widget.initialSecdeItem,
                    onNavigateToPage: widget.onNavigateToPage,
                    isDark: isDark,
                    cardBg: cardBg,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    goldAccent: goldAccent,
                    emeraldGreen: emeraldGreen,
                  ),
                ],
              ),
            ),
            TilavetSecdesiDebtBar(
              debt: debt,
              isDark: isDark,
              emeraldGreen: emeraldGreen,
            ),
          ],
        ),
      ),
    );
  }
}
