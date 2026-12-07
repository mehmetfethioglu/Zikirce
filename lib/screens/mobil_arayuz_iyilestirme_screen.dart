import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/guide/hasibu_user_guide_models.dart';
import '../features/pdks/domain/pdks_models.dart';
import '../features/pdks/domain/pdks_print_builders.dart';
import '../features/pdks/presentation/providers/pdks_providers.dart';
import '../features/pdks/presentation/screens/hasibu_print_preview_dialog.dart';
import '../features/pdks/presentation/screens/hasibu_settings_view.dart';
import '../features/pdks/presentation/widgets/hasibu_user_guide_widgets.dart';
import '../providers/mobil_arayuz_iyilestirme_provider.dart';
import 'mobil_employee_cards_sliver.dart';
import 'mobil_kpi_and_filter_sections.dart';
import 'mobil_navigation_and_actions.dart';
import 'mobil_top_header_section.dart';

export 'mobil_gps_checkin_dialog.dart' show MobileGpsPosition;

/// Modern Mobil Kullanıcı Arayüzü Ekranı.
/// Tek elle rahat kullanım, responsive kart hiyerarşisi ve akıcı dokunmatik etkileşim.
class MobilArayuzIyilestirmeScreen extends ConsumerWidget {
  const MobilArayuzIyilestirmeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = HasibuPalette.of(context);

    return Scaffold(
      backgroundColor: pal.bg,
      appBar: const _MobileDashboardAppBar(),
      body: RefreshIndicator(
        color: const Color(0xFF0284C7),
        backgroundColor: pal.card,
        onRefresh: () async {
          await ref.read(mobileUiProvider.notifier).triggerMobileRefresh(
            onRefreshCallback: () async {
              await pullTerminalAndShowPopup(context, ref);
            },
          );
        },
        child: const CustomScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: MobileTopHeaderSection()),
            SliverToBoxAdapter(child: MobileFilterAndSearchSection()),
            MobileEmployeeSliverList(),
          ],
        ),
      ),
      bottomNavigationBar: const MobileBottomNavigationBar(),
    );
  }
}

class _MobileDashboardAppBar extends ConsumerWidget
    implements PreferredSizeWidget {
  const _MobileDashboardAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  void _openPrintPreview(BuildContext context, WidgetRef ref) {
    final s = ref.read(pdksDashboardProvider);
    final doc = HasibuPrintBuilders.buildLiveAttendanceListDocument(
      companySettings: s.companySettings,
      selectedDateKey: s.selectedDate,
      filterDescription: s.searchQuery.trim().isNotEmpty
          ? 'Mobil Görünüm • Arama: "${s.searchQuery.trim()}"'
          : 'Mobil Görünüm',
      items: s.visibleStatuses,
      totalCount: s.totalCount,
      presentCount: s.presentCount,
      lateCount: s.lateCount,
      absentCount: s.absentCount,
      onLeaveCount: s.onLeaveCount,
      sickReportCount: s.sickReportCount,
    );
    showHasibuPrintPreviewDialog(context, ref, document: doc);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = HasibuPalette.of(context);
    final companySettings = ref.watch(
      pdksDashboardProvider.select((s) => s.companySettings),
    );
    final authSession = ref.watch(
      pdksDashboardProvider.select((s) => s.authSession),
    );
    final densityMode = ref.watch(
      mobileUiProvider.select((s) => s.densityMode),
    );
    final isCompact = densityMode == MobileDensityMode.compact;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: pal.card,
      foregroundColor: pal.textPrimary,
      titleSpacing: 12,
      title: Row(
        children: [
          CompanyLogoBadge(
            key: const ValueKey('mobile_company_logo_badge'),
            settings: companySettings,
            size: 32,
            borderRadius: 8,
            onTap: authSession.canAccess(HasibuModule.systemSettings)
                ? () => showCompanyLogoDialog(context, ref)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  companySettings.companyName,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                Text(
                  'Mobil PDKS & Saha Yönetimi',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: pal.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        const HasibuGuideInfoButton(topicId: HasibuGuideTopicId.livePdks),
        IconButton(
          key: const ValueKey('mobile_print_list_button'),
          tooltip: 'Listeyi Yazdır',
          icon: const Icon(Icons.print_outlined, size: 20),
          onPressed: () => _openPrintPreview(context, ref),
        ),
        IconButton(
          tooltip: isCompact ? 'Ferah Kart Görünümü' : 'Kompakt Liste',
          icon: Icon(
            isCompact ? Icons.view_agenda_rounded : Icons.view_headline_rounded,
            size: 20,
            color: const Color(0xFF0284C7),
          ),
          onPressed: () =>
              ref.read(mobileUiProvider.notifier).toggleDensityMode(),
        ),
        const UserThemeSelectorBar(compact: true),
        IconButton(
          tooltip: 'Hızlı İşlemler',
          icon: const Icon(Icons.more_vert_rounded, size: 20),
          onPressed: () => showMobileActionMenu(context, ref),
        ),
        const SizedBox(width: 4),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: pal.border),
      ),
    );
  }
}
