import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/hasibu_security_service.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'hasibu_login_screen.dart';
import 'hasibu_release_notes_dialog.dart';
import 'hasibu_shell_chrome.dart';
import 'hasibu_shell_destinations.dart';
import 'hasibu_shell_sidebar.dart';
import 'pdks_operational_dialogs.dart';

export 'hr_requests_compliance_view.dart'
    show HrRequestsAndComplianceView, showHrRequestsAndComplianceDialog;
export 'pdks_operational_dialogs.dart'
    show showCreateHrRequestDialog, showPuantajCsvExportDialog;

/// Hasibu ana uygulama kabuğu (masaüstü yan menü, mobil çekmece + alt çubuk).
class HasibuShellScreen extends ConsumerStatefulWidget {
  const HasibuShellScreen({super.key});

  @override
  ConsumerState<HasibuShellScreen> createState() => _HasibuShellScreenState();
}

class _HasibuShellScreenState extends ConsumerState<HasibuShellScreen>
    with WidgetsBindingObserver {
  String _selectedDestId = 'live_pdks';
  bool _isAppInBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HasibuSecurityService.setFlagSecureEnabled(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final shouldShield = state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    if (_isAppInBackground != shouldShield && mounted) {
      setState(() => _isAppInBackground = shouldShield);
    }
  }

  void _selectDestination(HasibuShellDestination dest) {
    setState(() => _selectedDestId = dest.id);
    if (ref.read(pdksDashboardProvider).activeModule != dest.module) {
      ref.read(pdksDashboardProvider.notifier).selectModule(dest.module);
    }
  }

  void _syncDestinationForModule(
    HasibuModule nextModule,
    List<HasibuModule> allowedModules,
  ) {
    final pending = ref.read(pdksDashboardProvider).pendingHrRequestsCount;
    final all = resolveHasibuShellDestinations(
      context: context,
      ref: ref,
      allowedModules: allowedModules,
      pendingHrCount: pending,
    );
    if (all.isEmpty) return;
    final current = all.where((d) => d.id == _selectedDestId);
    if (current.isEmpty || current.first.module != nextModule) {
      final target = all.firstWhere(
        (d) => d.module == nextModule,
        orElse: () => all.first,
      );
      if (mounted && _selectedDestId != target.id) {
        setState(() => _selectedDestId = target.id);
      }
    }
  }

  void _syncInitialDestinationOnLogin() {
    final state = ref.read(pdksDashboardProvider);
    final activeMods = HasibuModule.filterActive(
      state.authSession.allowedModules,
    );
    final all = resolveHasibuShellDestinations(
      context: context,
      ref: ref,
      allowedModules: activeMods,
      pendingHrCount: state.pendingHrRequestsCount,
    );
    if (all.isEmpty) return;
    final initial = all.firstWhere(
      (d) => d.module == state.activeModule,
      orElse: () => all.first,
    );
    if (mounted) {
      setState(() => _selectedDestId = initial.id);
    }
  }

  void _openSettings(
    AuthSession authSession,
    List<HasibuShellDestination> destinations,
    HasibuShellDestination selectedDest,
  ) {
    if (authSession.canAccess(HasibuModule.systemSettings)) {
      final settingsDest = destinations.firstWhere(
        (d) => d.id == 'company_branches',
        orElse: () => selectedDest,
      );
      _selectDestination(settingsDest);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const HasibuPersonalSettingsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authSession =
        ref.watch(pdksDashboardProvider.select((s) => s.authSession));
    final allowedModules = HasibuModule.filterActive(authSession.allowedModules);

    ref.listen<HasibuModule>(
      pdksDashboardProvider.select((s) => s.activeModule),
      (_, next) => _syncDestinationForModule(next, allowedModules),
    );
    ref.listen<bool>(
      pdksDashboardProvider.select((s) => s.authSession.isAuthenticated),
      (prev, isAuth) {
        if (isAuth && prev != true) _syncInitialDestinationOnLogin();
      },
    );

    if (!authSession.isAuthenticated) return const HasibuLoginScreen();

    final isWide = MediaQuery.sizeOf(context).width >= 860;
    final companySettings =
        ref.watch(pdksDashboardProvider.select((s) => s.companySettings));
    final pendingHrCount =
        ref.watch(pdksDashboardProvider.select((s) => s.pendingHrRequestsCount));
    final pal = HasibuPalette.of(context);
    final destinations = resolveHasibuShellDestinations(
      context: context,
      ref: ref,
      allowedModules: allowedModules,
      pendingHrCount: pendingHrCount,
    );
    final selectedDest = destinations.firstWhere(
      (d) => d.id == _selectedDestId,
      orElse: () => destinations.first,
    );
    final mobileBottomDests = selectMobileBottomDestinations(destinations);
    final mobileBottomIdx =
        mobileBottomDests.indexWhere((d) => d.id == selectedDest.id);

    return Scaffold(
      backgroundColor: pal.bg,
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: pal.card,
              child: SafeArea(
                child: HasibuShellSidebar(
                  companySettings: companySettings,
                  destinations: destinations,
                  selectedDestId: selectedDest.id,
                  showHeader: true,
                  onSelect: (dest) {
                    _selectDestination(dest);
                    Navigator.of(context).pop();
                  },
                  onOpenReleaseNotes: () {
                    Navigator.of(context).pop();
                    showHasibuReleaseNotesDialog(context);
                  },
                ),
              ),
            ),
      appBar: HasibuShellAppBar(
        isWide: isWide,
        companySettings: companySettings,
        selectedDest: selectedDest,
        authSession: authSession,
        onTapLogo: authSession.canAccess(HasibuModule.systemSettings)
            ? () => showCompanyLogoDialog(context, ref)
            : null,
        onTapSettings: () =>
            _openSettings(authSession, destinations, selectedDest),
        onLogout: () => ref.read(pdksDashboardProvider.notifier).logout(),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              const HasibuReadOnlyPaywallBanner(),
              Expanded(
                child: isWide
                    ? _WideShellSplitBody(
                        companySettings: companySettings,
                        destinations: destinations,
                        selectedDest: selectedDest,
                        pal: pal,
                        onSelect: _selectDestination,
                      )
                    : selectedDest.view,
              ),
            ],
          ),
          if (_isAppInBackground &&
              selectedDest.module != HasibuModule.employeePortal)
            HasibuBackgroundSecurityShield(
              companyName: companySettings.companyName,
            ),
        ],
      ),
      bottomNavigationBar: isWide || mobileBottomDests.length < 2
          ? null
          : HasibuMobileBottomNavBar(
              destinations: mobileBottomDests,
              selectedIndex: mobileBottomIdx,
              onSelect: _selectDestination,
            ),
    );
  }
}

class _WideShellSplitBody extends StatelessWidget {
  final CompanySettings companySettings;
  final List<HasibuShellDestination> destinations;
  final HasibuShellDestination selectedDest;
  final HasibuPalette pal;
  final ValueChanged<HasibuShellDestination> onSelect;

  const _WideShellSplitBody({
    required this.companySettings,
    required this.destinations,
    required this.selectedDest,
    required this.pal,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 244,
          child: HasibuShellSidebar(
            companySettings: companySettings,
            destinations: destinations,
            selectedDestId: selectedDest.id,
            showHeader: false,
            onSelect: onSelect,
            onOpenReleaseNotes: () => showHasibuReleaseNotesDialog(context),
          ),
        ),
        VerticalDivider(width: 1, thickness: 1, color: pal.border),
        Expanded(child: selectedDest.view),
      ],
    );
  }
}
