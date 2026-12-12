import 'package:flutter/material.dart';

import '../../../../core/services/google_drive_sync_service.dart';
import 'hasibu_theme_palette.dart';

String _formatProfileDateTimeShort(DateTime? dt) {
  if (dt == null) return '-';
  final d = dt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Aynı Google Drive hesabında çoklu şifreli yedek profili (kasa slotu) yönetimi.
class CloudProfileSlotsSection extends StatelessWidget {
  final HasibuPalette pal;
  final TextEditingController profileIdCtrl;
  final TextEditingController profileLabelCtrl;
  final String activeProfileId;
  final List<CloudBackupProfileInfo> availableBackups;
  final bool isBusy;
  final bool isScanningProfiles;
  final Future<void> Function() onSaveProfile;
  final Future<void> Function() onScanProfiles;
  final Future<void> Function(String profileId) onSelectProfile;
  final Future<void> Function(String profileId) onRestoreProfile;

  const CloudProfileSlotsSection({
    super.key,
    required this.pal,
    required this.profileIdCtrl,
    required this.profileLabelCtrl,
    required this.activeProfileId,
    required this.availableBackups,
    required this.isBusy,
    required this.isScanningProfiles,
    required this.onSaveProfile,
    required this.onScanProfiles,
    required this.onSelectProfile,
    required this.onRestoreProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aynı Gmail Hesabında Çoklu Yedek Profili (Kasa Slotu)',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: pal.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Aynı Google Drive hesabında farklı şube, işletme veya sorumlu kullanıcılar için birbirine karışmayan ayrı şifreli kasalar oluşturabilirsiniz.',
            style: TextStyle(fontSize: 11, color: pal.textSecondary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 190,
                child: TextField(
                  controller: profileIdCtrl,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Profil Kodu',
                    hintText: 'default / sube_bursa',
                  ),
                ),
              ),
              SizedBox(
                width: 220,
                child: TextField(
                  controller: profileLabelCtrl,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Profil / Kasa Adı',
                    hintText: 'Ana İşletme Kasası',
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey('btn_save_cloud_profile'),
                onPressed: onSaveProfile,
                icon: const Icon(Icons.save_outlined, size: 16),
                label: const Text('Profili Kaydet'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('btn_scan_cloud_profiles'),
                onPressed: isScanningProfiles ? null : onScanProfiles,
                icon: isScanningProfiles
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.manage_search_rounded, size: 17),
                label: const Text('Buluttaki Profilleri Tara'),
              ),
            ],
          ),
          if (availableBackups.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final pInfo in availableBackups)
              _CloudProfileBackupCard(
                pal: pal,
                info: pInfo,
                isActive: pInfo.profileId == activeProfileId,
                isBusy: isBusy,
                onSelect: () => onSelectProfile(pInfo.profileId),
                onRestore: () => onRestoreProfile(pInfo.profileId),
              ),
          ],
        ],
      ),
    );
  }
}

class _CloudProfileBackupCard extends StatelessWidget {
  final HasibuPalette pal;
  final CloudBackupProfileInfo info;
  final bool isActive;
  final bool isBusy;
  final Future<void> Function() onSelect;
  final Future<void> Function() onRestore;

  const _CloudProfileBackupCard({
    required this.pal,
    required this.info,
    required this.isActive,
    required this.isBusy,
    required this.onSelect,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive ? const Color(0xFF10B981) : pal.border,
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${info.profileId} • ${info.fileName}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: pal.textPrimary,
                ),
              ),
              Text(
                '${info.source} • ${(info.sizeBytes / 1024).toStringAsFixed(1)} KB • ${_formatProfileDateTimeShort(info.modifiedTime)}',
                style: TextStyle(fontSize: 11, color: pal.textSecondary),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: onSelect,
                child: const Text('Seç'),
              ),
              FilledButton.tonal(
                onPressed: isBusy ? null : onRestore,
                child: const Text('Yükle'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
