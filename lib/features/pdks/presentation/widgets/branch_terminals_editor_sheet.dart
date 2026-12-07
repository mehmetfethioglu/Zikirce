import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/branch_terminal_models.dart';
import '../../domain/pdks_models.dart';
import '../providers/terminal_management_controller.dart';
import 'hasibu_theme_palette.dart';

Future<void> showBranchTerminalsEditorSheet(
  BuildContext context,
  WidgetRef ref,
  Branch branch,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _BranchTerminalsDialog(branch: branch),
  );
}

class _BranchTerminalsDialog extends ConsumerStatefulWidget {
  final Branch branch;
  const _BranchTerminalsDialog({required this.branch});

  @override
  ConsumerState<_BranchTerminalsDialog> createState() =>
      _BranchTerminalsDialogState();
}

class _BranchTerminalsDialogState extends ConsumerState<_BranchTerminalsDialog> {
  final _nameCtrl = TextEditingController();
  final _ipCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '4370');
  final _machineCtrl = TextEditingController(text: '1');
  final _commKeyCtrl = TextEditingController(text: '0');
  final _slugCtrl = TextEditingController();
  TerminalProtocolType _protocol = TerminalProtocolType.zktecoTcp;
  String? _editingId;
  String? _feedback;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ipCtrl.dispose();
    _portCtrl.dispose();
    _machineCtrl.dispose();
    _commKeyCtrl.dispose();
    _slugCtrl.dispose();
    super.dispose();
  }

  void _startEdit(BranchTerminal t) {
    setState(() {
      _editingId = t.id;
      _nameCtrl.text = t.name;
      _ipCtrl.text = t.ipAddress;
      _portCtrl.text = t.port.toString();
      _machineCtrl.text = t.machineNo.toString();
      _commKeyCtrl.text = t.commKey.toString();
      _slugCtrl.text = t.deviceSlug;
      _protocol = t.protocolType;
    });
  }

  void _saveForm() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final terminal = BranchTerminal(
      id: _editingId ??
          'term_${widget.branch.id}_${DateTime.now().microsecondsSinceEpoch}',
      branchId: widget.branch.id,
      name: name,
      protocolType: _protocol,
      ipAddress: _ipCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? 4370,
      machineNo: int.tryParse(_machineCtrl.text.trim()) ?? 1,
      commKey: int.tryParse(_commKeyCtrl.text.trim()) ?? 0,
      deviceSlug: _slugCtrl.text.trim(),
    );
    ref.read(branchTerminalsProvider.notifier).saveTerminal(terminal);
    setState(() {
      _editingId = null;
      _nameCtrl.clear();
      _ipCtrl.clear();
      _slugCtrl.clear();
      _feedback = '${terminal.name} kaydedildi.';
    });
  }

  Future<void> _runAction(Future<String> Function() action) async {
    final msg = await action();
    if (mounted) setState(() => _feedback = msg);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(branchTerminalsProvider);
    final terminals = state.terminalsForBranch(widget.branch.id);
    final pal = HasibuPalette.of(context);

    return AlertDialog(
      title: Text('${widget.branch.name} — Terminaller & Sağlık'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_feedback != null && _feedback!.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: pal.accentSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_feedback!, style: const TextStyle(fontSize: 12.5)),
                ),
              for (final t in terminals)
                _TerminalCardTile(
                  terminal: t,
                  isBusy: state.isBusy,
                  onEdit: () => _startEdit(t),
                  onHealth: () => _runAction(
                    () => ref
                        .read(branchTerminalsProvider.notifier)
                        .checkTerminalHealth(t),
                  ),
                  onRemoteClock: () => _runAction(
                    () => ref
                        .read(branchTerminalsProvider.notifier)
                        .dispatchRemoteCommand(t, BranchCommandAction.syncClock),
                  ),
                  onClearLogs: () => _runAction(
                    () => ref
                        .read(branchTerminalsProvider.notifier)
                        .clearTerminalLogsAfterBackup(t),
                  ),
                  onDelete: () => ref
                      .read(branchTerminalsProvider.notifier)
                      .deleteTerminal(t.id),
                ),
              const SizedBox(height: 12),
              _TerminalFormBox(
                isEditing: _editingId != null,
                nameCtrl: _nameCtrl,
                ipCtrl: _ipCtrl,
                portCtrl: _portCtrl,
                machineCtrl: _machineCtrl,
                commKeyCtrl: _commKeyCtrl,
                slugCtrl: _slugCtrl,
                protocol: _protocol,
                onProtocolChanged: (p) => setState(() => _protocol = p),
                onSave: _saveForm,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}

class _TerminalCardTile extends StatelessWidget {
  final BranchTerminal terminal;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onHealth;
  final VoidCallback onRemoteClock;
  final VoidCallback onClearLogs;
  final VoidCallback onDelete;

  const _TerminalCardTile({
    required this.terminal,
    required this.isBusy,
    required this.onEdit,
    required this.onHealth,
    required this.onRemoteClock,
    required this.onClearLogs,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final health = terminal.health;
    final pct = health?.memoryUsagePercent ?? 0;
    final warn = health?.isCapacityWarning ?? false;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: warn ? const Color(0xFFDC2626) : pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${terminal.name} (${terminal.protocolType.label})',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
              ),
              IconButton(
                tooltip: 'Düzenle',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
              IconButton(
                tooltip: 'Sil',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
              ),
            ],
          ),
          Text(
            'IP: ${terminal.ipAddress.isEmpty ? "-" : terminal.ipAddress}:${terminal.port} • Cihaz #${terminal.machineNo} • Slug: ${terminal.deviceSlug}',
            style: TextStyle(fontSize: 11.5, color: pal.textSecondary),
          ),
          if (health != null) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: (pct / 100.0).clamp(0.0, 1.0),
              color: warn ? const Color(0xFFDC2626) : const Color(0xFF059669),
            ),
            const SizedBox(height: 4),
            Text(
              'Kapasite: ${health.logCount}/${health.logCapacityMax} (%${pct.toStringAsFixed(1)}) • ${health.userCount} kişi${warn ? " • KAPASİTE UYARISI!" : ""}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: warn ? FontWeight.w700 : FontWeight.w500,
                color: warn ? const Color(0xFFDC2626) : pal.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: isBusy ? null : onHealth,
                icon: const Icon(Icons.monitor_heart_outlined, size: 15),
                label: const Text('Sağlık'),
              ),
              OutlinedButton.icon(
                onPressed: isBusy ? null : onRemoteClock,
                icon: const Icon(Icons.cloud_sync_outlined, size: 15),
                label: const Text('Uzaktan Saat Eşitle'),
              ),
              OutlinedButton.icon(
                onPressed: isBusy ? null : onClearLogs,
                icon: const Icon(Icons.cleaning_services_outlined, size: 15),
                label: const Text('Log Temizle'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TerminalFormBox extends StatelessWidget {
  final bool isEditing;
  final TextEditingController nameCtrl;
  final TextEditingController ipCtrl;
  final TextEditingController portCtrl;
  final TextEditingController machineCtrl;
  final TextEditingController commKeyCtrl;
  final TextEditingController slugCtrl;
  final TerminalProtocolType protocol;
  final ValueChanged<TerminalProtocolType> onProtocolChanged;
  final VoidCallback onSave;

  const _TerminalFormBox({
    required this.isEditing,
    required this.nameCtrl,
    required this.ipCtrl,
    required this.portCtrl,
    required this.machineCtrl,
    required this.commKeyCtrl,
    required this.slugCtrl,
    required this.protocol,
    required this.onProtocolChanged,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    Widget field(TextEditingController ctrl, String label, {Key? key}) => TextField(
          key: key,
          controller: ctrl,
          decoration: InputDecoration(labelText: label, isDense: true),
        );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEditing ? 'Terminali Güncelle' : 'Yeni Terminal Ekle',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 8),
          field(nameCtrl, 'Terminal Adı (ör. Ana Kapı, Yemekhane)', key: const ValueKey('terminal_name_field')),
          const SizedBox(height: 8),
          DropdownButtonFormField<TerminalProtocolType>(
            initialValue: protocol,
            decoration: const InputDecoration(labelText: 'Protokol', isDense: true),
            items: [for (final p in TerminalProtocolType.values) DropdownMenuItem(value: p, child: Text(p.label))],
            onChanged: (v) { if (v != null) onProtocolChanged(v); },
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(flex: 3, child: field(ipCtrl, 'IP Adresi', key: const ValueKey('terminal_ip_field'))),
            const SizedBox(width: 8),
            Expanded(child: field(portCtrl, 'Port')),
            const SizedBox(width: 8),
            Expanded(child: field(machineCtrl, 'Cihaz No')),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: field(commKeyCtrl, 'CommKey')),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: field(slugCtrl, 'Köprü Cihaz Kodu (slug)')),
          ]),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const ValueKey('terminal_save_button'),
            onPressed: onSave,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: Text(isEditing ? 'Değişiklikleri Kaydet' : 'Terminal Ekle'),
          ),
        ],
      ),
    );
  }
}
