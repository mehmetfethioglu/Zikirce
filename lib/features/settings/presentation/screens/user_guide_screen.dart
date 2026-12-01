import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/battery_optimization_service.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../dashboard/presentation/widgets/whats_new_bottom_sheet.dart';
import '../../data/user_guide_catalog.dart';
import '../../domain/user_guide_models.dart';
import '../widgets/user_guide_faq_card.dart';
import '../widgets/user_guide_hero_banner.dart';
import '../widgets/user_guide_search_controls.dart';
import '../widgets/user_guide_showcase_carousel.dart';
import '../widgets/user_guide_step_card.dart';
import 'share_card_screen.dart';
import 'widgets_preview_screen.dart';

class UserGuideScreen extends ConsumerStatefulWidget {
  const UserGuideScreen({super.key});

  @override
  ConsumerState<UserGuideScreen> createState() => _UserGuideScreenState();
}

class _UserGuideScreenState extends ConsumerState<UserGuideScreen> {
  late final TextEditingController _searchController;
  String _searchQuery = '';
  String _selectedCategory = 'all';

  String _runtimeVersionName = ChangelogService.effectiveVersionName;
  int _runtimeVersionCode = ChangelogService.effectiveVersionCode;

  final Set<int> _expandedGuideIds = {1, 6, 10, 13, 17};
  final Set<int> _expandedFaqIds = {1};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(_onSearchChanged);
    _loadRuntimeVersion();
  }

  void _onSearchChanged() {
    final next = _searchController.text;
    if (next != _searchQuery) {
      setState(() => _searchQuery = next);
    }
  }

  Future<void> _loadRuntimeVersion() async {
    final info = await ChangelogService.getRuntimeVersion();
    if (!mounted) return;
    setState(() {
      _runtimeVersionName = info.versionName;
      _runtimeVersionCode = info.versionCode;
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _handleRouteOrAction(String routeOrAction) {
    HapticService.selectionClick();
    if (routeOrAction == 'ACTION_SHARE_STUDIO') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ShareCardScreen()),
      );
      return;
    }
    if (routeOrAction == 'ACTION_WIDGETS_PREVIEW') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const WidgetsPreviewScreen()),
      );
      return;
    }
    if (routeOrAction.startsWith('/mushaf') ||
        routeOrAction.startsWith('/mukabele') ||
        routeOrAction.startsWith('/ezber') ||
        routeOrAction.startsWith('/fiqh') ||
        routeOrAction.startsWith('/sessions') ||
        routeOrAction.startsWith('/onboarding') ||
        routeOrAction.startsWith('/privacy')) {
      context.push(routeOrAction);
    } else if (routeOrAction == '/settings') {
      Navigator.of(context).maybePop();
    } else {
      context.go(routeOrAction);
    }
  }

  Future<void> _handleFaqAction(String actionKey) async {
    HapticService.selectionClick();
    switch (actionKey) {
      case 'battery':
        final opened =
            await BatteryOptimizationService.openBatterySaverNoRestrictions();
        if (!opened && mounted) Navigator.of(context).maybePop();
        break;
      case 'mushaf':
        if (mounted) context.push('/mushaf?page=1');
        break;
      case 'settings':
        if (mounted) Navigator.of(context).maybePop();
        break;
      case 'kuran':
        if (mounted) context.go('/kuran');
        break;
      case 'widgets':
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const WidgetsPreviewScreen()),
          );
        }
        break;
    }
  }

  void _onQuickKeywordTap(String tag) {
    final isSelected =
        normalizeGuideSearch(_searchQuery) == normalizeGuideSearch(tag);
    if (isSelected) {
      _searchController.clear();
      return;
    }
    _searchController.text = tag;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: _searchController.text.length),
    );
  }

  void _toggleAllGuides(List<GuideStepItem> filteredGuides) {
    HapticService.selectionClick();
    setState(() {
      if (_expandedGuideIds.length == filteredGuides.length) {
        _expandedGuideIds.clear();
      } else {
        _expandedGuideIds.addAll(filteredGuides.map((e) => e.id));
      }
    });
  }

  void _toggleGuideItem(int id) {
    setState(() {
      if (_expandedGuideIds.contains(id)) {
        _expandedGuideIds.remove(id);
      } else {
        _expandedGuideIds.add(id);
      }
    });
  }

  void _toggleFaqItem(int id) {
    setState(() {
      if (_expandedFaqIds.contains(id)) {
        _expandedFaqIds.remove(id);
      } else {
        _expandedFaqIds.add(id);
      }
    });
  }

  List<GuideStepItem> get _filteredGuideItems => UserGuideCatalog.guideItems
      .where((item) =>
          (_selectedCategory == 'all' ||
              item.categoryId == _selectedCategory) &&
          item.matchesQuery(_searchQuery))
      .toList();

  List<FaqGuideItem> get _filteredFaqItems => UserGuideCatalog.faqItems
      .where((faq) => faq.matchesQuery(_searchQuery))
      .toList();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final isDark = colors.statusBrightness == Brightness.light;
    final filteredGuides = _filteredGuideItems;
    final filteredFaqs = _filteredFaqItems;
    final isSearching = _searchQuery.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: _UserGuideAppBar(
        colors: colors,
        isTr: isTr,
        versionName: _runtimeVersionName,
        onShowChangelog: () => WhatsNewBottomSheet.showHistory(context),
        onStartTour: () => context.push('/onboarding?fromSettings=true'),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
        children: [
          UserGuideHeroBanner(
            colors: colors,
            isTr: isTr,
            isDark: isDark,
            versionName: _runtimeVersionName,
            versionCode: _runtimeVersionCode,
            onVersionTap: () => WhatsNewBottomSheet.showHistory(context),
          ),
          const SizedBox(height: 14),
          UserGuideSearchBar(
            controller: _searchController,
            searchQuery: _searchQuery,
            isTr: isTr,
            colors: colors,
            onQuickKeywordTap: _onQuickKeywordTap,
            onClear: _searchController.clear,
          ),
          const SizedBox(height: 12),
          UserGuideCategoryChips(
            categories: UserGuideCatalog.categories,
            selectedCategory: _selectedCategory,
            isTr: isTr,
            colors: colors,
            onSelected: (id) => setState(() => _selectedCategory = id),
          ),
          const SizedBox(height: 16),
          if (!isSearching && _selectedCategory == 'all') ...[
            UserGuideSectionHeader(
              icon: Icons.auto_awesome_rounded,
              title: isTr
                  ? 'Öne Çıkan Özellik Vitrini'
                  : 'Interactive Feature Showcase',
              subtitle: isTr
                  ? 'Zikirce\'nin 5 temel mimari modülünü keşfedin ve doğrudan deneyin'
                  : 'Explore Zikirce\'s 5 core architectural pillars and try them live',
              colors: colors,
            ),
            const SizedBox(height: 10),
            UserGuideShowcaseCarousel(
              items: UserGuideCatalog.showcaseItems,
              colors: colors,
              isTr: isTr,
              isDark: isDark,
              onOpenRoute: _handleRouteOrAction,
            ),
            const SizedBox(height: 22),
          ],
          UserGuideSectionHeader(
            icon: Icons.menu_book_rounded,
            title: isTr
                ? 'Adım Adım Kullanım Kılavuzu (${filteredGuides.length})'
                : 'Step-by-Step User Manual (${filteredGuides.length})',
            subtitle: isTr
                ? 'Detaylı adımları, püf noktalarını ve hızlı geçiş butonlarını görmek için başlıklara dokunun'
                : 'Tap any topic to view numbered steps, pro tips, and direct navigation buttons',
            colors: colors,
            trailing: _ExpandAllButton(
              allExpanded: _expandedGuideIds.length == filteredGuides.length,
              isTr: isTr,
              accentColor: colors.accent,
              onPressed: () => _toggleAllGuides(filteredGuides),
            ),
          ),
          const SizedBox(height: 10),
          if (filteredGuides.isEmpty)
            UserGuideEmptyState(
              searchQuery: _searchQuery,
              colors: colors,
              isTr: isTr,
              onResetFilters: () => setState(() {
                _searchController.clear();
                _selectedCategory = 'all';
              }),
            )
          else
            UserGuideGroupedList(
              items: filteredGuides,
              categories: UserGuideCatalog.categories,
              selectedCategory: _selectedCategory,
              expandedGuideIds: _expandedGuideIds,
              colors: colors,
              isTr: isTr,
              isSearching: isSearching,
              onToggleExpand: _toggleGuideItem,
              onOpenRoute: _handleRouteOrAction,
            ),
          const SizedBox(height: 24),
          if (filteredFaqs.isNotEmpty) ...[
            UserGuideSectionHeader(
              icon: Icons.help_outline_rounded,
              title: isTr
                  ? 'Sıkça Sorulan Sorular & Sorun Giderme'
                  : 'Frequently Asked Questions & Troubleshooting',
              subtitle: isTr
                  ? 'En sık karşılaşılan sorular ve tek dokunuşla çözüm kısayolları'
                  : 'Common questions and one-tap resolution shortcuts',
              colors: colors,
            ),
            const SizedBox(height: 10),
            ...filteredFaqs.map(
              (faq) => UserGuideFaqCard(
                faq: faq,
                colors: colors,
                isTr: isTr,
                isExpanded: isSearching || _expandedFaqIds.contains(faq.id),
                onToggle: () => _toggleFaqItem(faq.id),
                onActionTap: () => _handleFaqAction(faq.actionKey),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UserGuideAppBar extends StatelessWidget implements PreferredSizeWidget {
  final AppThemeColors colors;
  final bool isTr;
  final String versionName;
  final VoidCallback onShowChangelog;
  final VoidCallback onStartTour;

  const _UserGuideAppBar({
    required this.colors,
    required this.isTr,
    required this.versionName,
    required this.onShowChangelog,
    required this.onStartTour,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: colors.pageBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_ios_new_rounded,
          color: colors.primaryText,
          size: 20,
        ),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Flexible(
            child: Text(
              isTr ? 'Kullanım Kılavuzu & Rehber' : 'User Guide & Manual',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: colors.primaryText,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              HapticService.selectionClick();
              onShowChangelog();
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colors.accent.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                'v$versionName',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: colors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextButton.icon(
            onPressed: () {
              HapticService.selectionClick();
              onStartTour();
            },
            style: TextButton.styleFrom(
              foregroundColor: colors.accent,
              backgroundColor: colors.accent.withValues(alpha: 0.1),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: colors.accent.withValues(alpha: 0.25)),
              ),
            ),
            icon: const Icon(Icons.play_circle_outline_rounded, size: 16),
            label: Text(
              isTr ? 'İlk Kurulum Turu' : 'Intro Tour',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _ExpandAllButton extends StatelessWidget {
  final bool allExpanded;
  final bool isTr;
  final Color accentColor;
  final VoidCallback onPressed;

  const _ExpandAllButton({
    required this.allExpanded,
    required this.isTr,
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        allExpanded
            ? (isTr ? 'Tümünü Daralt' : 'Collapse All')
            : (isTr ? 'Tümünü Aç' : 'Expand All'),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: accentColor,
        ),
      ),
    );
  }
}
