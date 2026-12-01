import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/google_drive_backup_service.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Varsayılan Drive yedeğinden geri yükleme onay penceresi.
Future<bool?> showOnboardingDefaultRestoreDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        context.l10n.translate('Settings_RestoreFromCloud'),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: Text(
        context.l10n.isTurkish
            ? 'Google Drive bulutundaki varsayılan yedek dosyası indirilip geri yüklenecektir.'
            : 'The default backup file on Google Drive cloud will be downloaded and restored.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(context.l10n.translate('Common_Cancel')),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF236B56),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(context.l10n.translate('Settings_RestoreFromCloud')),
        ),
      ],
    ),
  );
}

/// Buluttaki çoklu Drive yedeklerinden birini seçtiren alt çekmece.
Future<CloudBackupInfo?> showOnboardingBackupPickerSheet(
  BuildContext context,
  List<CloudBackupInfo> backups,
) {
  return showModalBottomSheet<CloudBackupInfo>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _OnboardingBackupPickerBody(backups: backups),
  );
}

class _OnboardingBackupPickerBody extends StatelessWidget {
  final List<CloudBackupInfo> backups;

  const _OnboardingBackupPickerBody({required this.backups});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: colors.borderStroke, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('☁️', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Text(
                  l10n.translate('Settings_SelectCloudBackup'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primaryText),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.translate('Settings_SelectCloudBackupDesc'),
              style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: backups.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, index) => _OnboardingBackupItemTile(
                  item: backups[index],
                  isNewest: index == 0,
                  colors: colors,
                  newestLabel: l10n.translate('Settings_Newest'),
                  onTap: () => Navigator.of(ctx).pop(backups[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingBackupItemTile extends StatelessWidget {
  final CloudBackupInfo item;
  final bool isNewest;
  final AppThemeColors colors;
  final String newestLabel;
  final VoidCallback onTap;

  const _OnboardingBackupItemTile({
    required this.item,
    required this.isNewest,
    required this.colors,
    required this.newestLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = item.modifiedTime;
    final dateStr =
        '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isNewest ? colors.accent : colors.borderStroke,
            width: isNewest ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isNewest ? colors.accent.withValues(alpha: 0.15) : colors.pageBackground,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(item.isLocal ? '💾' : (isNewest ? '⭐' : '☁️'), style: const TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(item.displayName, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
                      if (isNewest) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0xFF10B981), borderRadius: BorderRadius.circular(6)),
                          child: Text(newestLabel, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('📅 $dateStr • 📱 ${item.deviceName}', style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt)),
                  if (item.streakCount != null || item.zikirCount != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '🔥 Seri: ${item.streakCount ?? 0} • 📿 Zikir: ${item.zikirCount ?? 0}',
                      style: TextStyle(fontSize: 11, color: colors.accent, fontWeight: FontWeight.bold),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.download_rounded, color: colors.accent, size: 22),
          ],
        ),
      ),
    );
  }
}
