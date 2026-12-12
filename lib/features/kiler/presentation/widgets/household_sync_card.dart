import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/household_sync_models.dart';
import '../../domain/household_sync_service.dart';
import 'household_sync_sheet.dart';

/// Compact summary card on [ShoppingAndProfileScreen] for shared household pantry & list sync.
class HouseholdSyncCard extends StatelessWidget {
  const HouseholdSyncCard({super.key});

  String _formatSyncTime(int epochMs) {
    if (epochMs <= 0) return 'Az önce';
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HouseholdSyncState>(
      valueListenable: HouseholdSyncService.instance,
      builder: (context, syncState, _) {
        final hh = syncState.household;
        if (hh == null) {
          return _UnlinkedHouseholdCard(
            onManage: () => HouseholdSyncSheet.show(context),
          );
        }
        return _LinkedHouseholdCard(
          household: hh,
          isSyncing: syncState.isSyncing,
          lastSyncLabel: _formatSyncTime(hh.lastSyncedAt),
          onSyncNow: () => HouseholdSyncService.instance.syncNow(),
          onManage: () => HouseholdSyncSheet.show(context),
        );
      },
    );
  }
}

class _UnlinkedHouseholdCard extends StatelessWidget {
  final VoidCallback onManage;

  const _UnlinkedHouseholdCard({required this.onManage});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BioMinimalUi.cardDecoration(context, radius: 18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.pastelSkyTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.groups_rounded, color: context.accentSecondary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ortak Ev Kileri',
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Aile veya ev arkadaşlarınla dolabı ve alışveriş listesini canlı paylaş',
                  style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onManage,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryEmerald,
              side: const BorderSide(color: AppColors.primaryEmerald),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            child: const Text('Kur / Katıl', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _LinkedHouseholdCard extends StatelessWidget {
  final HouseholdInfo household;
  final bool isSyncing;
  final String lastSyncLabel;
  final VoidCallback onSyncNow;
  final VoidCallback onManage;

  const _LinkedHouseholdCard({
    required this.household,
    required this.isSyncing,
    required this.lastSyncLabel,
    required this.onSyncNow,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onManage,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryEmerald.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.home_work_rounded, color: AppColors.primaryEmerald, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          household.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textPrimaryColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryEmerald.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          household.inviteCode,
                          style: const TextStyle(
                            color: AppColors.primaryEmerald,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${household.members.length} üye · Son eşitleme $lastSyncLabel',
                    style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: isSyncing ? null : onSyncNow,
              tooltip: 'Şimdi Eşitle',
              icon: isSyncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryEmerald),
                    )
                  : const Icon(Icons.sync_rounded, color: AppColors.primaryEmerald),
            ),
          ],
        ),
      ),
    );
  }
}
