import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/employee_profile_avatar.dart';
import '../widgets/hasibu_theme_palette.dart';
import '../widgets/hasibu_user_guide_widgets.dart';
import 'hasibu_shell_destinations.dart';

/// Hasibu ana kabuk üst çubuğu (`AppBar`).
class HasibuShellAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isWide;
  final CompanySettings companySettings;
  final HasibuShellDestination selectedDest;
  final AuthSession authSession;
  final VoidCallback? onTapLogo;
  final VoidCallback onTapSettings;
  final VoidCallback onLogout;

  const HasibuShellAppBar({
    super.key,
    required this.isWide,
    required this.companySettings,
    required this.selectedDest,
    required this.authSession,
    required this.onTapLogo,
    required this.onTapSettings,
    required this.onLogout,
  });

  @override
  Size get preferredSize => Size.fromHeight((isWide ? 54 : 52) + 1);

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: isWide ? 54 : 52,
      titleSpacing: isWide ? 16 : 8,
      backgroundColor: pal.card,
      foregroundColor: pal.textPrimary,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: pal.border),
      ),
      title: Row(
        children: [
          CompanyLogoBadge(
            key: const ValueKey('appbar_company_logo_badge'),
            settings: companySettings,
            size: isWide ? 32 : 28,
            borderRadius: 8,
            onTap: onTapLogo,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  companySettings.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: isWide ? 14.5 : 13,
                    letterSpacing: -0.2,
                    color: pal.textPrimary,
                  ),
                ),
                Text(
                  selectedDest.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: pal.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        HasibuGuideInfoButton(topicId: selectedDest.id),
        IconButton(
          key: const ValueKey('appbar_settings_button'),
          visualDensity: VisualDensity.compact,
          tooltip: 'Ayarlar',
          onPressed: onTapSettings,
          icon: Icon(
            Icons.settings_outlined,
            size: 20,
            color: selectedDest.id == 'company_branches'
                ? pal.accent
                : pal.textSecondary,
          ),
        ),
        IconButton(
          key: const ValueKey('appbar_logout_button'),
          visualDensity: VisualDensity.compact,
          tooltip: 'Oturumu Kapat (${authSession.displayName})',
          onPressed: onLogout,
          icon: const Icon(
            Icons.logout_rounded,
            color: Color(0xFFDC2626),
            size: 20,
          ),
        ),
        const SizedBox(width: 6),
      ],
    );
  }
}

/// Salt-okunur lisans koruma bandı ([LIC-05]).
class HasibuReadOnlyPaywallBanner extends ConsumerWidget {
  const HasibuReadOnlyPaywallBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLocked = ref.watch(
      pdksDashboardProvider.select((s) => s.isCommercialWriteLocked),
    );
    final licenseMsg = ref.watch(
      pdksDashboardProvider.select((s) => s.licenseStatusMessage),
    );
    if (!isLocked) return const SizedBox.shrink();

    return Container(
      key: const ValueKey('read_only_paywall_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: const Color(0xFFDC2626),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_clock_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'SALT-OKUNUR (READ-ONLY) KORUMA MODU: $licenseMsg • Verileriniz güvende; Tenfei D35 çekimi, Excel/CSV Puantaj dışa aktarımı, İK onayı ve Drive senkronizasyonu kilitlendi.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          FilledButton.tonal(
            key: const ValueKey('restore_license_demo_button'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFFDC2626),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => ref
                .read(pdksDashboardProvider.notifier)
                .setSubscriptionExpiredForDemo(false),
            child: const Text(
              'Lisansı Yenile / Aktifleştir',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mobil uygulama arka plana alındığında İK/Yönetici ekranlarını gizleyen kalkan ([AUD-03]).
class HasibuBackgroundSecurityShield extends StatelessWidget {
  final String companyName;

  const HasibuBackgroundSecurityShield({
    super.key,
    required this.companyName,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xFF0F172A),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.security_rounded,
                color: Color(0xFF38BDF8),
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                companyName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'İK ve Yönetici Verileri Korunuyor (FLAG_SECURE)',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mobil alt gezinti çubuğu (`NavigationBar`).
class HasibuMobileBottomNavBar extends StatelessWidget {
  final List<HasibuShellDestination> destinations;
  final int selectedIndex;
  final ValueChanged<HasibuShellDestination> onSelect;

  const HasibuMobileBottomNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
      indicatorColor: selectedIndex < 0
          ? Colors.transparent
          : const Color(0xFF0284C7).withValues(alpha: 0.14),
      onDestinationSelected: (idx) => onSelect(destinations[idx]),
      destinations: [
        for (final d in destinations)
          NavigationDestination(
            icon: Icon(d.icon, size: 21),
            selectedIcon: Icon(
              d.selectedIcon,
              size: 21,
              color: selectedIndex < 0 ? null : const Color(0xFF0284C7),
            ),
            label: d.mobileShortLabel,
          ),
      ],
    );
  }
}
