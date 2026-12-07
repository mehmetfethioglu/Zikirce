import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/pdks/domain/pdks_models.dart';
import '../features/pdks/presentation/providers/pdks_providers.dart';

/// [HW-06] Mobil saha konum verisi (Sahte GPS `position.isMocked` denetimi için).
class MobileGpsPosition {
  final double latitude;
  final double longitude;
  final bool isMocked;

  const MobileGpsPosition({
    required this.latitude,
    required this.longitude,
    this.isMocked = false,
  });
}

/// [HW-06] Mobil konumda `position.isMocked` (Sahte GPS) kontrolü yaparak yoklama gönderir.
Future<String> submitMobileGpsCheckIn({
  required WidgetRef ref,
  required Employee employee,
  required Branch branch,
  required bool isCheckIn,
  required MobileGpsPosition position,
}) {
  return ref.read(pdksDashboardProvider.notifier).recordBranchMobileCheckIn(
        employee: employee,
        branch: branch,
        source: AttendanceSource.mobileGps,
        isCheckIn: isCheckIn,
        currentLat: position.latitude,
        currentLng: position.longitude,
        isMockedGps: position.isMocked,
      );
}

/// Mobil saha GPS yoklama iletişim kutusunu açar.
Future<void> showMobileGpsCheckInDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final state = ref.read(pdksDashboardProvider);
  if (state.dailyStatuses.isEmpty || state.branches.isEmpty) return;
  await showDialog<void>(
    context: context,
    builder: (_) => _MobileGpsCheckInDialog(
      employee: state.dailyStatuses.first.employee,
      branches: state.branches,
      isSingleBranchScoped: state.isSingleBranchScoped,
    ),
  );
}

class _MobileGpsCheckInDialog extends ConsumerStatefulWidget {
  final Employee employee;
  final List<Branch> branches;
  final bool isSingleBranchScoped;

  const _MobileGpsCheckInDialog({
    required this.employee,
    required this.branches,
    required this.isSingleBranchScoped,
  });

  @override
  ConsumerState<_MobileGpsCheckInDialog> createState() =>
      _MobileGpsCheckInDialogState();
}

class _MobileGpsCheckInDialogState
    extends ConsumerState<_MobileGpsCheckInDialog> {
  late Branch _selectedBranch;
  bool _simulateMockedGps = false;

  @override
  void initState() {
    super.initState();
    _selectedBranch = widget.branches.first;
  }

  Future<void> _submit() async {
    final position = MobileGpsPosition(
      latitude: _selectedBranch.latitude,
      longitude: _selectedBranch.longitude,
      isMocked: _simulateMockedGps,
    );
    final res = await submitMobileGpsCheckIn(
      ref: ref,
      employee: widget.employee,
      branch: _selectedBranch,
      isCheckIn: true,
      position: position,
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(res)));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mobil Saha GPS Yoklama (Geofence + Anti-Spoof)'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _selectedBranch.id,
              decoration: const InputDecoration(labelText: 'Şube'),
              items: [
                for (final b in widget.branches)
                  DropdownMenuItem(value: b.id, child: Text(b.name)),
              ],
              onChanged: widget.isSingleBranchScoped
                  ? null
                  : (v) {
                      if (v == null) return;
                      setState(() {
                        _selectedBranch =
                            widget.branches.firstWhere((b) => b.id == v);
                      });
                    },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Sahte Konum (position.isMocked) Testi',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Açıkken hareket reddedilir ve anomali çipine düşürülür.',
                style: TextStyle(fontSize: 11),
              ),
              value: _simulateMockedGps,
              onChanged: (v) => setState(() => _simulateMockedGps = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Kaydı Gönder'),
        ),
      ],
    );
  }
}
