import 'package:flutter/material.dart';

import '../../domain/pdks_models.dart';
import '../widgets/hasibu_theme_palette.dart';

/// Tek bir şube & PDKS cihaz satır kartı.
class BranchSettingsRow extends StatelessWidget {
  final Branch branch;
  final VoidCallback onTest;
  final VoidCallback onDiagnostics;
  final VoidCallback onEdit;
  final VoidCallback? onManageTerminals;
  final int terminalCount;
  final VoidCallback? onDelete;

  const BranchSettingsRow({
    super.key,
    required this.branch,
    required this.onTest,
    required this.onDiagnostics,
    required this.onEdit,
    this.onManageTerminals,
    this.terminalCount = 0,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _BranchInfoSummary(branch: branch),
          _BranchRowActions(
            onTest: onTest,
            onDiagnostics: onDiagnostics,
            onEdit: onEdit,
            onManageTerminals: onManageTerminals,
            terminalCount: terminalCount,
            onDelete: onDelete,
          ),
        ],
      ),
    );
  }
}

class _BranchInfoSummary extends StatelessWidget {
  final Branch branch;

  const _BranchInfoSummary({required this.branch});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final Color statusColor =
        branch.hasTerminal ? const Color(0xFF059669) : pal.accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            branch.hasTerminal ? Icons.router_rounded : Icons.storefront_rounded,
            size: 20,
            color: statusColor,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      branch.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: pal.chip,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      branch.code,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: pal.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _BranchMetadataChips(branch: branch),
            ],
          ),
        ),
      ],
    );
  }
}

class _BranchMetadataChips extends StatelessWidget {
  final Branch branch;

  const _BranchMetadataChips({required this.branch});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lan_outlined, size: 13, color: pal.textMuted),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                branch.hasTerminal
                    ? '${branch.terminalIp ?? "-"}:${branch.terminalPort}'
                    : 'Yalnızca Mobil GPS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: pal.textSecondary),
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_on_outlined, size: 13, color: pal.textMuted),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '${branch.latitude}, ${branch.longitude} (${branch.geofenceRadiusMeters.round()}m)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: pal.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BranchRowActions extends StatelessWidget {
  final VoidCallback onTest;
  final VoidCallback onDiagnostics;
  final VoidCallback onEdit;
  final VoidCallback? onManageTerminals;
  final int terminalCount;
  final VoidCallback? onDelete;

  const _BranchRowActions({
    required this.onTest,
    required this.onDiagnostics,
    required this.onEdit,
    this.onManageTerminals,
    this.terminalCount = 0,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: onTest,
          icon: const Icon(Icons.network_check_rounded, size: 15),
          label: const Text('Test'),
        ),
        OutlinedButton.icon(
          onPressed: onDiagnostics,
          icon: const Icon(Icons.radar_rounded, size: 15),
          label: const Text('Tanılama'),
        ),
        if (onManageTerminals != null)
          OutlinedButton.icon(
            onPressed: onManageTerminals,
            icon: const Icon(Icons.devices_other_rounded, size: 15),
            label: Text('Terminaller ($terminalCount)'),
          ),
        FilledButton.tonalIcon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 15),
          label: const Text('Düzenle'),
        ),
        if (onDelete != null)
          IconButton(
            tooltip: 'Şubeyi Sil',
            color: const Color(0xFFDC2626),
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 19),
          ),
      ],
    );
  }
}
