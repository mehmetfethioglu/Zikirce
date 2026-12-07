import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/pdks/domain/pdks_models.dart';
import '../features/pdks/presentation/providers/pdks_providers.dart';
import '../features/pdks/presentation/screens/hasibu_settings_view.dart';

/// Mobil hızlı işlemler alt menüsünü açar.
void showMobileActionMenu(BuildContext context, WidgetRef ref) {
  final pal = HasibuPalette.of(context);
  final authSession = ref.read(
    pdksDashboardProvider.select((s) => s.authSession),
  );

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: pal.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _MobileActionMenuSheet(
      parentContext: context,
      sheetContext: ctx,
      ref: ref,
      authSession: authSession,
    ),
  );
}

class _MobileActionMenuSheet extends StatelessWidget {
  final BuildContext parentContext;
  final BuildContext sheetContext;
  final WidgetRef ref;
  final AuthSession authSession;

  const _MobileActionMenuSheet({
    required this.parentContext,
    required this.sheetContext,
    required this.ref,
    required this.authSession,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: pal.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading:
                  const Icon(Icons.radar_rounded, color: Color(0xFF0284C7)),
              title: const Text('Cihaz Bağlantı Tanılama (Tenfei D35)'),
              subtitle: const Text('TCP 4370 soket ve veri akış testi'),
              onTap: () {
                Navigator.pop(sheetContext);
                showTerminalDiagnosticsDialog(parentContext, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cloud_sync_rounded,
                  color: Color(0xFF10B981)),
              title: const Text('Google Drive & Gmail Eşitleme'),
              subtitle: const Text('Bulut yedekleme ve anlık veri aktarımı'),
              onTap: () {
                Navigator.pop(sheetContext);
                showGmailDriveSyncDialog(parentContext, ref);
              },
            ),
            if (authSession.canAccess(HasibuModule.systemSettings))
              ListTile(
                leading: const Icon(Icons.settings_suggest_rounded,
                    color: Color(0xFFF59E0B)),
                title: const Text('Sistem & Firma Parametreleri'),
                subtitle: const Text('Şubeler, vardiyalar ve kullanıcı yetkileri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  ref
                      .read(pdksDashboardProvider.notifier)
                      .selectModule(HasibuModule.systemSettings);
                },
              ),
            const Divider(),
            ListTile(
              leading:
                  const Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
              title: Text(
                'Oturumu Kapat (${authSession.displayName})',
                style: const TextStyle(
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                ref.read(pdksDashboardProvider.notifier).logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Mobil Alt Gezinme Çubuğu.
class MobileBottomNavigationBar extends ConsumerWidget {
  const MobileBottomNavigationBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = HasibuPalette.of(context);
    final activeModule =
        ref.watch(pdksDashboardProvider.select((s) => s.activeModule));
    final allowedModules = HasibuModule.filterActive(
      ref.watch(
        pdksDashboardProvider.select((s) => s.authSession.allowedModules),
      ),
    );

    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: pal.card,
        border: Border(top: BorderSide(color: pal.border, width: 1)),
      ),
      child: Row(
        children: [
          for (final m in allowedModules)
            Expanded(
              child: InkWell(
                onTap: () =>
                    ref.read(pdksDashboardProvider.notifier).selectModule(m),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _moduleIcon(m),
                      color: m == activeModule
                          ? const Color(0xFF0284C7)
                          : pal.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _shortModuleTitle(m),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: m == activeModule
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: m == activeModule
                            ? const Color(0xFF0284C7)
                            : pal.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static IconData _moduleIcon(HasibuModule m) {
    return switch (m) {
      HasibuModule.pdksHr => Icons.fingerprint_rounded,
      HasibuModule.leanProduction => Icons.precision_manufacturing_rounded,
      HasibuModule.preAccounting => Icons.account_balance_wallet_rounded,
      HasibuModule.branchStore => Icons.storefront_rounded,
      HasibuModule.employeePortal => Icons.badge_rounded,
      HasibuModule.systemSettings => Icons.tune_rounded,
    };
  }

  static String _shortModuleTitle(HasibuModule m) {
    return switch (m) {
      HasibuModule.pdksHr => 'PDKS',
      HasibuModule.leanProduction => 'Üretim',
      HasibuModule.preAccounting => 'Muhasebe',
      HasibuModule.branchStore => 'Şube POS',
      HasibuModule.employeePortal => 'Portal',
      HasibuModule.systemSettings => 'Ayarlar',
    };
  }
}
