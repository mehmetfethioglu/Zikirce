import 'package:flutter/material.dart';

import '../../../../core/services/google_drive_sync_service.dart';
import '../../domain/pdks_models.dart';
import 'hasibu_theme_palette.dart';

String _formatBranchDateTimeShort(DateTime? dt) {
  if (dt == null) return '-';
  final d = dt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Şube yüz okutma köprü cihaz kutuları (hasibu_branch_inbox_*.enc) yönetim kartı.
class BranchInboxSyncSection extends StatelessWidget {
  final HasibuPalette pal;
  final List<Branch> branches;
  final List<BranchInboxDeviceStatus> inboxStatuses;
  final int? selectedBranchId;
  final bool isBusy;
  final bool isPulling;
  final ValueChanged<int?> onBranchChanged;
  final Future<void> Function() onPullInboxes;
  final Future<void> Function(Branch branch) onCopyConfigJson;

  const BranchInboxSyncSection({
    super.key,
    required this.pal,
    required this.branches,
    required this.inboxStatuses,
    required this.selectedBranchId,
    required this.isBusy,
    required this.isPulling,
    required this.onBranchChanged,
    required this.onPullInboxes,
    required this.onCopyConfigJson,
  });

  @override
  Widget build(BuildContext context) {
    Branch? selectedBranch;
    if (branches.isNotEmpty) {
      selectedBranch = branches.firstWhere(
        (b) => b.id == selectedBranchId,
        orElse: () => branches.first,
      );
    }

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
            'Şube Yüz Okutma Köprüleri (Otomatik Cihaz Kutuları)',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: pal.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Her şube akıllı terazisi kendi şifreli cihaz kutusuna (hasibu_branch_inbox_*.enc) yazar; merkez verileri çakışmasız otomatik birleştirir.',
            style: TextStyle(fontSize: 11, color: pal.textSecondary),
          ),
          const SizedBox(height: 8),
          if (inboxStatuses.isEmpty)
            Text(
              'Henüz şube cihaz kutusu senkronize edilmedi (her 60 sn\'de bir otomatik taranır).',
              style: TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: pal.textSecondary,
              ),
            )
          else
            for (final item in inboxStatuses)
              _BranchInboxItemCard(pal: pal, item: item),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.tonalIcon(
                key: const ValueKey('btn_pull_branch_inboxes'),
                onPressed: (isBusy || isPulling) ? null : onPullInboxes,
                icon: isPulling
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded, size: 17),
                label: const Text('Şube Kutularını Şimdi Çek'),
              ),
              if (branches.isNotEmpty && selectedBranch != null) ...[
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<int>(
                    key: ValueKey<int>(selectedBranch.id),
                    initialValue: selectedBranch.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Kurulacak Şube',
                    ),
                    items: [
                      for (final b in branches)
                        DropdownMenuItem<int>(
                          value: b.id,
                          child: Text(
                            b.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: onBranchChanged,
                  ),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('btn_copy_branch_bridge_config'),
                  onPressed: isBusy
                      ? null
                      : () => onCopyConfigJson(selectedBranch!),
                  icon: const Icon(Icons.copy_all_rounded, size: 17),
                  label: const Text('Şube Köprüsü Ayar JSON Kopyala'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BranchInboxItemCard extends StatelessWidget {
  final HasibuPalette pal;
  final BranchInboxDeviceStatus item;

  const _BranchInboxItemCard({required this.pal, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: pal.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.hub_rounded,
            size: 16,
            color: Color(0xFF10B981),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.branchName.isNotEmpty ? item.branchName : item.deviceSlug} • ${item.fileName}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: pal.textPrimary,
                  ),
                ),
                Text(
                  '${item.logCount} hareket • ${item.source} • ${_formatBranchDateTimeShort(item.modifiedTime)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: pal.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
