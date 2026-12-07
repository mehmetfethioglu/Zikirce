import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';

/// Yeni şube & cihaz ekleme veya mevcut şube ayarlarını düzenleme iletişim kutusu.
Future<void> showBranchSettingsEditorDialog(
  BuildContext context,
  WidgetRef ref,
  Branch? existing,
) async {
  final branches = ref.read(pdksDashboardProvider).branches;
  final nextId = existing?.id ??
      (branches.isEmpty
          ? 1
          : branches.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1);

  await showDialog<void>(
    context: context,
    builder: (_) => _BranchEditorDialog(
      nextId: nextId,
      existing: existing,
    ),
  );
}

class _BranchEditorDialog extends ConsumerStatefulWidget {
  final int nextId;
  final Branch? existing;

  const _BranchEditorDialog({
    required this.nextId,
    required this.existing,
  });

  @override
  ConsumerState<_BranchEditorDialog> createState() =>
      _BranchEditorDialogState();
}

class _BranchEditorDialogState extends ConsumerState<_BranchEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _ipCtrl;
  late final TextEditingController _portCtrl;
  late final TextEditingController _machineCtrl;
  late final TextEditingController _latCtrl;
  late final TextEditingController _lngCtrl;
  late final TextEditingController _radiusCtrl;
  late final TextEditingController _commKeyCtrl;
  late bool _hasTerminal;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _codeCtrl = TextEditingController(text: e?.code ?? '');
    _ipCtrl = TextEditingController(text: e?.terminalIp ?? '');
    _portCtrl = TextEditingController(text: (e?.terminalPort ?? 4370).toString());
    _machineCtrl = TextEditingController(text: (e?.machineNo ?? 1).toString());
    _latCtrl = TextEditingController(text: (e?.latitude ?? 0.0).toString());
    _lngCtrl = TextEditingController(text: (e?.longitude ?? 0.0).toString());
    _radiusCtrl = TextEditingController(
      text: (e?.geofenceRadiusMeters ?? 150).round().toString(),
    );
    _commKeyCtrl = TextEditingController(
      text: (e?.terminalCommKey ?? 0).toString(),
    );
    _hasTerminal = e?.hasTerminal ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _ipCtrl.dispose();
    _portCtrl.dispose();
    _machineCtrl.dispose();
    _commKeyCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _radiusCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    final id = widget.nextId;
    final branch = Branch(
      id: id,
      code: _codeCtrl.text.trim().isEmpty
          ? 'SUBE_$id'
          : _codeCtrl.text.trim().toUpperCase(),
      name: _nameCtrl.text.trim(),
      hasTerminal: _hasTerminal,
      terminalIp: _ipCtrl.text.trim(),
      terminalPort: int.tryParse(_portCtrl.text.trim()) ?? 4370,
      machineNo: int.tryParse(_machineCtrl.text.trim()) ?? 1,
      terminalCommKey: int.tryParse(_commKeyCtrl.text.trim()) ?? 0,
      qrSecret: widget.existing?.qrSecret ?? 'DISABLED',
      latitude: double.tryParse(_latCtrl.text.trim()) ?? 0.0,
      longitude: double.tryParse(_lngCtrl.text.trim()) ?? 0.0,
      geofenceRadiusMeters: double.tryParse(_radiusCtrl.text.trim()) ?? 150.0,
    );
    await ref.read(pdksDashboardProvider.notifier).saveBranch(branch);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AlertDialog(
      title: Text(
        existing == null
            ? 'Yeni Şube & Cihaz Ekle'
            : '${existing.name} Ayarlarını Düzenle',
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BranchBasicFields(
                nameCtrl: _nameCtrl,
                codeCtrl: _codeCtrl,
                hasTerminal: _hasTerminal,
                onChangedHasTerminal: (v) => setState(() => _hasTerminal = v),
              ),
              const SizedBox(height: 8),
              _BranchTerminalFields(
                ipCtrl: _ipCtrl,
                portCtrl: _portCtrl,
                machineCtrl: _machineCtrl,
                commKeyCtrl: _commKeyCtrl,
              ),
              const SizedBox(height: 10),
              _BranchGpsFields(
                latCtrl: _latCtrl,
                lngCtrl: _lngCtrl,
                radiusCtrl: _radiusCtrl,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('İptal'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _BranchBasicFields extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController codeCtrl;
  final bool hasTerminal;
  final ValueChanged<bool> onChangedHasTerminal;

  const _BranchBasicFields({
    required this.nameCtrl,
    required this.codeCtrl,
    required this.hasTerminal,
    required this.onChangedHasTerminal,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Şube / Lokasyon Adı (örn. Merkez Şube)',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: codeCtrl,
          decoration: const InputDecoration(
            labelText: 'Şube Kısa Kodu (örn. MERKEZ)',
          ),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Bu Şubede Yüz / Parmak İzi Terminali Var',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: const Text('Açıksa TCP 4370 üzerinden otomatik veri çekilir'),
          value: hasTerminal,
          onChanged: onChangedHasTerminal,
        ),
      ],
    );
  }
}

class _BranchTerminalFields extends StatelessWidget {
  final TextEditingController ipCtrl;
  final TextEditingController portCtrl;
  final TextEditingController machineCtrl;
  final TextEditingController commKeyCtrl;

  const _BranchTerminalFields({
    required this.ipCtrl,
    required this.portCtrl,
    required this.machineCtrl,
    required this.commKeyCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: ipCtrl,
                decoration: const InputDecoration(labelText: 'Cihaz IP Adresi'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: portCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Port (4370)'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: machineCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Makine No'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: commKeyCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Terminal İletişim Şifresi (CommKey)',
            helperText: 'Varsayılan 0 yerine şifreli CommKey',
          ),
        ),
      ],
    );
  }
}

class _BranchGpsFields extends StatelessWidget {
  final TextEditingController latCtrl;
  final TextEditingController lngCtrl;
  final TextEditingController radiusCtrl;

  const _BranchGpsFields({
    required this.latCtrl,
    required this.lngCtrl,
    required this.radiusCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: latCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'GPS Enlem (Lat)'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: lngCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'GPS Boylam (Lng)'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: radiusCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Yarıçap (m)'),
          ),
        ),
      ],
    );
  }
}
