import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/pdks_providers.dart';
import 'auto_cloud_sync_interval_control.dart';
import 'cloud_restore_dialog.dart';
import 'hasibu_theme_palette.dart';

String _formatQuickDateTimeShort(DateTime? dt) {
  if (dt == null) return '-';
  final d = dt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Ayarlar ekranı için kompakt Bulut Yedekleme hızlı işlem & otomatik yedekleme kartı.
class CloudBackupQuickCard extends ConsumerWidget {
  final Future<String?> Function()? onPickFolder;
  final VoidCallback? onOpenCenter;

  static Future<void> Function(
    BuildContext context,
    WidgetRef ref, {
    Future<String?> Function()? onPickFolder,
  })? defaultOpenCenter;

  const CloudBackupQuickCard({
    super.key,
    this.onPickFolder,
    this.onOpenCenter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = HasibuPalette.of(context);
    final syncStatus =
        ref.watch(pdksDashboardProvider.select((s) => s.syncStatus));
    final isCloudBusy =
        ref.watch(pdksDashboardProvider.select((s) => s.isCloudBusy));
    final autoEnabled = ref.watch(
      pdksDashboardProvider
          .select((s) => s.companySettings.autoCloudBackupEnabled),
    );
    final autoMinutes = ref.watch(
      pdksDashboardProvider
          .select((s) => s.companySettings.autoCloudBackupMinutes),
    );
    final profileId = ref.watch(
      pdksDashboardProvider.select((s) => s.companySettings.cloudProfileId),
    );
    final profileLabel = ref.watch(
      pdksDashboardProvider.select((s) => s.companySettings.cloudProfileLabel),
    );

    final openCenterCallback = onOpenCenter ??
        (defaultOpenCenter != null
            ? () => defaultOpenCenter!(
                  context,
                  ref,
                  onPickFolder: onPickFolder,
                )
            : null);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.backup_rounded,
                    size: 18,
                    color: Color(0xFF0284C7),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Bulut Yedekleme & Otomasyon • Kasa: $profileLabel ($profileId)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              AutoCloudSyncInlineControl(
                enabled: autoEnabled,
                minutes: autoMinutes,
                onToggleEnabled: (val) => ref
                    .read(pdksDashboardProvider.notifier)
                    .updateCloudBackupSettings(autoCloudBackupEnabled: val),
                onIntervalChanged: (val) => ref
                    .read(pdksDashboardProvider.notifier)
                    .updateCloudBackupSettings(autoCloudBackupMinutes: val),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            syncStatus.lastSyncTime != null
                ? 'Son İşlem (${_formatQuickDateTimeShort(syncStatus.lastSyncTime)}): ${syncStatus.message}'
                : syncStatus.message,
            style: TextStyle(fontSize: 11.5, color: pal.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey('quick_btn_cloud_backup'),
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
                icon: isCloudBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_rounded, size: 17),
                label: const Text('Buluta Yedekle'),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey('quick_btn_cloud_restore'),
                onPressed: isCloudBusy
                    ? null
                    : () => showCloudRestoreDialog(context, ref),
                icon: const Icon(Icons.cloud_download_rounded, size: 17),
                label: const Text('Buluttan Yükle'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('quick_btn_open_cloud_center'),
                onPressed: openCenterCallback,
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text('Bulut Yedek Merkezi & Profiller'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
