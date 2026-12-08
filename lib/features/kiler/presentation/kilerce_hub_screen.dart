import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/changelog_service.dart';
import '../../../core/services/kilerce_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kilerce_logo_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../../network/domain/edge_worker_sync_service.dart';
import '../../onboarding/domain/user_guide_service.dart';
import '../../onboarding/presentation/kilerce_user_guide_screen.dart';
import '../../profile/presentation/widgets/profile_avatar_menu_button.dart';
import '../../recipes/domain/meal_module_notifier.dart';
import '../../recipes/presentation/meal_plan_home_screen.dart';
import '../../recipes/presentation/recipe_explorer_screen.dart';
import '../../taklit_tagsis/domain/taklit_tagsis_service.dart';
import '../domain/expiry_reminder_service.dart';
import '../domain/kiler_service.dart';
import 'shopping_and_profile_screen.dart';

class KilerceHubController {
  static ValueChanged<int>? _tabSwitcher;

  static void switchToTab(int index) {
    _tabSwitcher?.call(index);
  }
}

class KilerceHubScreen extends StatefulWidget {
  final int initialTabIndex;
  final bool autoShowUserGuide;

  const KilerceHubScreen({
    super.key,
    this.initialTabIndex = 0,
    this.autoShowUserGuide = true,
  });

  @override
  State<KilerceHubScreen> createState() => _KilerceHubScreenState();
}

class _KilerceHubScreenState extends State<KilerceHubScreen>
    with WidgetsBindingObserver {
  late int _currentIndex;
  bool _syncedInitialRecipesTab = false;
  Timer? _tagsisSyncTimer;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 2);
    KilerceHubController._tabSwitcher = _switchTab;
    if (KilerService.instance.value.pantryItems.isEmpty &&
        !KilerService.instance.value.isLoading) {
      KilerService.instance.loadAll();
    }
    if (widget.autoShowUserGuide) {
      WidgetsBinding.instance.addObserver(this);
      KilerceNotificationService.instance.startAutoSync();
      EdgeWorkerSyncService.initAutoSyncListener();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _runStartupPrompts();
      });
      _tagsisSyncTimer = Timer(const Duration(seconds: 3), () async {
        try {
          await TaklitTagsisService.syncLatestList();
        } catch (e) {
          debugPrint('KilerceHubScreen tagsis sync note: $e');
        }
      });
    }
  }

  Future<void> _runStartupPrompts() async {
    await _maybeShowFirstLaunchGuide();
    if (!mounted) return;
    await KilerceNotificationService.instance.requestPermissionIfNeededOnce();
    if (!mounted) return;
    unawaited(ExpiryReminderService.instance.checkAndNotifyIfNeeded());
    unawaited(
      KilerceNotificationService.instance.syncAllReminders(
        allowImmediateTodayAlert: true,
      ),
    );
    ChangelogService.checkAndShowOnStartup(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.autoShowUserGuide) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.resumed) {
      unawaited(KilerceNotificationService.instance.syncAllReminders());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_syncedInitialRecipesTab) {
      _syncedInitialRecipesTab = true;
      _syncRecipesTabActive(_currentIndex == 1);
    }
  }

  void _syncRecipesTabActive(bool active) {
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(mealModuleNotifierProvider.notifier)
          .setRecipesTabActive(active);
    } catch (e) {
      debugPrint('KilerceHubScreen._syncRecipesTabActive note: $e');
    }
  }

  Future<void> _maybeShowFirstLaunchGuide() async {
    final completed = await UserGuideService.instance.hasCompleted();
    if (completed || !mounted) return;
    await KilerceUserGuideScreen.show(context);
  }

  @override
  void dispose() {
    _tagsisSyncTimer?.cancel();
    if (widget.autoShowUserGuide) {
      WidgetsBinding.instance.removeObserver(this);
      KilerceNotificationService.instance.stopAutoSync();
      EdgeWorkerSyncService.dispose();
    }
    if (KilerceHubController._tabSwitcher == _switchTab) {
      KilerceHubController._tabSwitcher = null;
    }
    super.dispose();
  }

  void _switchTab(int index) {
    final clamped = index.clamp(0, 2);
    setState(() {
      _currentIndex = clamped;
    });
    _syncRecipesTabActive(clamped == 1);
    if (clamped == 0 || clamped == 1) {
      try {
        ProviderScope.containerOf(context, listen: false)
            .read(mealModuleNotifierProvider.notifier)
            .reloadProfile();
      } catch (e) {
        debugPrint('KilerceHubScreen._switchTab reloadProfile note: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const List<Widget> pages = [
      MealPlanHomeScreen(),
      RecipeExplorerScreen(),
      ShoppingAndProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KilerceTopHudBar(
              currentIndex: _currentIndex,
              onTabSelected: _switchTab,
            ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: pages,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _KilerceBottomDock(
        currentIndex: _currentIndex,
        onTap: _switchTab,
      ),
    );
  }
}

class KilerceTopHudBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const KilerceTopHudBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => onTabSelected(0),
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const KilerceLogoMark(
                  size: 32,
                  borderRadius: 10,
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kilerce',
                      style: TextStyle(
                        color: context.textPrimaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      AppLocalizations.of(context)?.brandTagline ??
                          'BARKOD • DOLAP • TARİF',
                      style: TextStyle(
                        color: context.accentPrimary,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          const ProfileAvatarMenuButton(),
        ],
      ),
    );
  }
}

class _KilerceBottomDock extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _KilerceBottomDock({
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int promptCount = ref.watch(
      mealModuleNotifierProvider.select((s) => s.activePrompts.length),
    );
    final l10n = AppLocalizations.of(context);

    return ValueListenableBuilder<KilerState>(
      valueListenable: KilerService.instance,
      builder: (context, state, _) {
        final shoppingCount = state.shoppingItems.length;

        return Container(
          decoration: BoxDecoration(
            color: context.surfaceColor,
            boxShadow: context.isDarkMode
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                    ),
                  ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: _DockTabItem(
                      index: 0,
                      currentIndex: currentIndex,
                      icon: Icons.calendar_today_rounded,
                      label: l10n?.tabMealPlan ?? 'Yemek Listem',
                      badgeText: promptCount > 0 ? '$promptCount' : null,
                      onTap: () => onTap(0),
                    ),
                  ),
                  Expanded(
                    child: _DockTabItem(
                      index: 1,
                      currentIndex: currentIndex,
                      icon: Icons.restaurant_menu_rounded,
                      label: l10n?.tabRecipes ?? 'Tarifler',
                      onTap: () => onTap(1),
                    ),
                  ),
                  Expanded(
                    child: _DockTabItem(
                      index: 2,
                      currentIndex: currentIndex,
                      icon: Icons.shopping_cart_checkout_rounded,
                      label: l10n?.tabShoppingProfile ?? 'Alışveriş',
                      badgeText: shoppingCount > 0 ? '$shoppingCount' : null,
                      onTap: () => onTap(2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DockTabItem extends StatelessWidget {
  final int index;
  final int currentIndex;
  final IconData icon;
  final String label;
  final String? badgeText;
  final VoidCallback onTap;

  const _DockTabItem({
    required this.index,
    required this.currentIndex,
    required this.icon,
    required this.label,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSelected = index == currentIndex;
    final Color activeColor = context.accentPrimary;
    final Color inactiveColor = context.textSecondaryColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: badgeText != null ? '$label ($badgeText)' : label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? context.pastelSageTint : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    color: isSelected ? activeColor : inactiveColor,
                    size: 22,
                  ),
                  if (badgeText != null)
                    Positioned(
                      right: -8,
                      top: -5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: context.pastelPeachTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeText!,
                          style: TextStyle(
                            color: context.accentWarm,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected ? activeColor : inactiveColor,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
