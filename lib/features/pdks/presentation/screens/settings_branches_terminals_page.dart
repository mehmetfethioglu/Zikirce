import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../providers/terminal_management_controller.dart';
import '../widgets/branch_terminals_editor_sheet.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'pdks_operational_dialogs.dart';
import 'settings_branch_editor_dialog.dart';
import 'settings_branch_row_card.dart';

/// 5. Şubeler & PDKS Terminalleri detay sayfası.
class BranchesAndTerminalsSettingsPage extends ConsumerStatefulWidget {
  const BranchesAndTerminalsSettingsPage({super.key});

  @override
  ConsumerState<BranchesAndTerminalsSettingsPage> createState() =>
      _BranchesAndTerminalsSettingsPageState();
}

class _BranchesAndTerminalsSettingsPageState
    extends ConsumerState<BranchesAndTerminalsSettingsPage> {
  String? _connectionTestFeedback;

  Future<void> _testBranch(Branch branch) async {
    setState(() {
      _connectionTestFeedback =
          '${branch.name} (${branch.terminalIp}:${branch.terminalPort}) test ediliyor...';
    });
    final diag = await ref
        .read(pdksDashboardProvider.notifier)
        .testBranchTerminalConnection(branch);
    if (mounted) {
      setState(() => _connectionTestFeedback = diag.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(
      pdksDashboardProvider.select((s) => s.branches),
    );
    final isPolling = ref.watch(
      pdksDashboardProvider.select((s) => s.isPollingTerminal),
    );
    final allTerminals = ref.watch(
      branchTerminalsProvider.select((s) => s.terminals),
    );

    return HasibuFullPageScaffold(
      maxWidth: 880,
      guideTopicId: HasibuGuideTopicId.settingsBranches,
      title: const Text(
        'Şubeler & PDKS Terminalleri',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BranchesActionBar(
            isPolling: isPolling,
            onAddBranch: () =>
                showBranchSettingsEditorDialog(context, ref, null),
            onDiagnostics: () => showTerminalDiagnosticsDialog(context, ref),
            onPull: () => pullTerminalAndShowPopup(context, ref),
          ),
          if (_connectionTestFeedback != null) ...[
            const SizedBox(height: 10),
            _BranchFeedbackBanner(message: _connectionTestFeedback!),
          ],
          const SizedBox(height: 12),
          for (int i = 0; i < branches.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            BranchSettingsRow(
              branch: branches[i],
              onTest: () => _testBranch(branches[i]),
              onDiagnostics: () => showTerminalDiagnosticsDialog(
                context,
                ref,
                initialBranch: branches[i],
              ),
              onEdit: () =>
                  showBranchSettingsEditorDialog(context, ref, branches[i]),
              terminalCount: allTerminals
                  .where((t) => t.branchId == branches[i].id)
                  .length,
              onManageTerminals: () =>
                  showBranchTerminalsEditorSheet(context, ref, branches[i]),
              onDelete: branches[i].id == 1
                  ? null
                  : () => ref
                      .read(pdksDashboardProvider.notifier)
                      .deleteBranch(branches[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _BranchesActionBar extends StatelessWidget {
  final bool isPolling;
  final VoidCallback onAddBranch;
  final VoidCallback onDiagnostics;
  final VoidCallback onPull;

  const _BranchesActionBar({
    required this.isPolling,
    required this.onAddBranch,
    required this.onDiagnostics,
    required this.onPull,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: onAddBranch,
            icon: const Icon(Icons.add_business_rounded, size: 17),
            label: const Text('Yeni Şube Ekle'),
          ),
          OutlinedButton.icon(
            key: const ValueKey('appbar_terminal_diag_button'),
            onPressed: onDiagnostics,
            icon: const Icon(Icons.radar_rounded, size: 17),
            label: const Text('Cihaz Bağlantı Kontrolü'),
          ),
          FilledButton.tonalIcon(
            key: const ValueKey('appbar_terminal_pull_button'),
            onPressed: isPolling ? null : onPull,
            icon: isPolling
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, size: 17),
            label: Text(isPolling ? 'Çekiliyor...' : 'Veri Çek'),
          ),
        ],
      ),
    );
  }
}

class _BranchFeedbackBanner extends StatelessWidget {
  final String message;

  const _BranchFeedbackBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: pal.accentSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pal.accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
          color: pal.textPrimary,
        ),
      ),
    );
  }
}
