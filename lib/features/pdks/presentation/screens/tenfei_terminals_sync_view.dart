import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/pdks_providers.dart';
import '../providers/terminal_management_controller.dart';
import '../widgets/branch_terminals_editor_sheet.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'cloud_backup_center_dialog.dart';
import 'pdks_operational_dialogs.dart';

/// Yüz Tanıma & Parmak İzi Terminali (TCP 4370) ve Gmail Bulut Eşitleme ekranı.
class TenfeiTerminalsAndSyncView extends ConsumerWidget {
  const TenfeiTerminalsAndSyncView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = ref.watch(pdksDashboardProvider.select((s) => s.branches));
    final autoPoll =
        ref.watch(pdksDashboardProvider.select((s) => s.autoPollEnabled));
    final syncStatus =
        ref.watch(pdksDashboardProvider.select((s) => s.syncStatus));
    final isCloudBusy =
        ref.watch(pdksDashboardProvider.select((s) => s.isCloudBusy));
    final gmail = ref.watch(
      pdksDashboardProvider.select((s) => s.companySettings.syncGmailAccount),
    );
    final terminalMsg =
        ref.watch(pdksDashboardProvider.select((s) => s.terminalStatusMessage));
    final allTerminals = ref.watch(
      branchTerminalsProvider.select((s) => s.terminals),
    );
    final pal = HasibuPalette.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pal.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.sensors_rounded, color: Color(0xFF0284C7)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Yüz Tanıma & Parmak İzi Terminali',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                  Switch(
                    value: autoPoll,
                    onChanged: (val) => ref
                        .read(pdksDashboardProvider.notifier)
                        .toggleAutoPoll(val),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: pal.subtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pal.border),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.router_outlined, size: 14, color: pal.textMuted),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                terminalMsg,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: pal.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cloud_done_outlined, size: 14, color: pal.textMuted),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${gmail.isEmpty ? "Drive" : gmail} · ${syncStatus.message}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: pal.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const ValueKey('tenfei_tab_pull_all_button'),
                          onPressed: () =>
                              pullTerminalAndShowPopup(context, ref),
                          icon: const Icon(Icons.download_rounded, size: 16),
                          label: const Text('Veri Çek'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              showTerminalDiagnosticsDialog(context, ref),
                          icon: const Icon(
                            Icons.radar_rounded,
                            size: 16,
                          ),
                          label: const Text('Tanılama'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              showGmailDriveSyncDialog(context, ref),
                          icon: const Icon(
                            Icons.alternate_email_rounded,
                            size: 16,
                          ),
                          label: const Text('Bulut Ayarı'),
                        ),
                        FilledButton.tonalIcon(
                          key: const ValueKey('tenfei_btn_cloud_backup'),
                          onPressed: isCloudBusy
                              ? null
                              : () async {
                                  final res = await ref
                                      .read(pdksDashboardProvider.notifier)
                                      .backupToCloudNow();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(res.message)),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.cloud_upload_rounded, size: 16),
                          label: const Text('Buluta Yedekle'),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('tenfei_btn_cloud_restore'),
                          onPressed: isCloudBusy
                              ? null
                              : () => showCloudRestoreDialog(context, ref),
                          icon: const Icon(
                            Icons.cloud_download_rounded,
                            size: 16,
                          ),
                          label: const Text('Buluttan Yükle'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: isCloudBusy
                              ? null
                              : () => ref
                                  .read(pdksDashboardProvider.notifier)
                                  .syncWithGoogleDriveNow(),
                          icon: const Icon(Icons.cloud_sync_rounded, size: 16),
                          label: const Text('Şimdi Eşitle'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Kayıtlı Terminaller & Şube Bağlantıları',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: pal.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        for (final b in branches)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: pal.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: pal.border),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    const Color(0xFF0284C7).withValues(alpha: 0.14),
                child: Icon(
                  b.hasTerminal
                      ? Icons.face_retouching_natural_rounded
                      : Icons.qr_code_2_rounded,
                  color: const Color(0xFF0284C7),
                  size: 20,
                ),
              ),
              title: Text(
                '${b.name} (${b.code})',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: pal.textPrimary,
                ),
              ),
              subtitle: Text(
                b.hasTerminal
                    ? 'Aktif Terminal • IP: ${b.terminalIp}:${b.terminalPort} (Cihaz No: ${b.machineNo})'
                    : 'Mobil GPS Geofence Modu (${b.geofenceRadiusMeters.round()}m) • IP: ${b.terminalIp}:${b.terminalPort}',
                style: TextStyle(fontSize: 12, color: pal.textSecondary),
              ),
              trailing: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        showBranchTerminalsEditorSheet(context, ref, b),
                    icon: const Icon(Icons.devices_other_rounded, size: 16),
                    label: Text(
                      'Terminaller (${allTerminals.where((t) => t.branchId == b.id).length})',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showTerminalDiagnosticsDialog(
                      context,
                      ref,
                      initialBranch: b,
                    ),
                    icon: const Icon(Icons.network_check_rounded, size: 16),
                    label: const Text('Bağlantı Kontrolü'),
                  ),
                  if (b.hasTerminal) ...[
                    OutlinedButton.icon(
                      key: ValueKey('sync_clock_btn_${b.id}'),
                      onPressed: () async {
                        final msg = await ref
                            .read(pdksDashboardProvider.notifier)
                            .syncBranchTerminalClock(b.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg)),
                          );
                        }
                      },
                      icon: const Icon(Icons.schedule_send_rounded, size: 16),
                      label: const Text('Saat Eşitle'),
                    ),
                    OutlinedButton.icon(
                      key: ValueKey('sync_staff_btn_${b.id}'),
                      onPressed: () async {
                        final msg = await ref
                            .read(pdksDashboardProvider.notifier)
                            .syncEmployeesToBranchTerminal(b.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg)),
                          );
                        }
                      },
                      icon: const Icon(Icons.sync_alt_rounded, size: 16),
                      label: const Text('Kadro Eşitle'),
                    ),
                  ],
                  FilledButton.tonal(
                    onPressed: () => pullTerminalAndShowPopup(
                      context,
                      ref,
                      onlyBranchId: b.id,
                    ),
                    child: const Text('Şimdi Çek'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
