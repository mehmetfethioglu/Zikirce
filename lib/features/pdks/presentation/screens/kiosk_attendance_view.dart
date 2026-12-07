import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/kiosk_biometric_engine.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../providers/terminal_management_controller.dart';
import '../widgets/hasibu_theme_palette.dart';

/// Tablet / Masaüstü Kiosk Yoklama & KVKK Korumalı Biyometrik Şablon Ekranı.
class KioskAttendanceView extends ConsumerStatefulWidget {
  const KioskAttendanceView({super.key});

  @override
  ConsumerState<KioskAttendanceView> createState() =>
      _KioskAttendanceViewState();
}

class _KioskAttendanceViewState extends ConsumerState<KioskAttendanceView> {
  final _cardCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _livenessController = LivenessChallengeController();
  int? _selectedBranchId;
  bool _isBusy = false;
  bool? _lastSuccess;
  String? _statusBanner;
  LivenessChallengeSession? _activeChallenge;

  @override
  void dispose() {
    _cardCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitPunch(int branchId, bool isCheckIn) async {
    if (_cardCtrl.text.trim().isEmpty || _pinCtrl.text.trim().isEmpty) {
      setState(() {
        _lastSuccess = false;
        _statusBanner = 'Kart numarası ve PIN alanlarını doldurun.';
      });
      return;
    }
    setState(() => _isBusy = true);
    final outcome = await ref.read(kioskAttendanceControllerProvider).submitKioskPunch(
          branchId: branchId,
          cardNo: _cardCtrl.text,
          pin: _pinCtrl.text,
          isCheckIn: isCheckIn,
        );
    if (mounted) {
      setState(() {
        _isBusy = false;
        _lastSuccess = outcome.success;
        _statusBanner = outcome.message;
        if (outcome.success) _pinCtrl.clear();
      });
    }
  }

  void _startLivenessCheck() {
    setState(() {
      _activeChallenge = _livenessController.createChallenge(stepCount: 2);
      _lastSuccess = null;
      _statusBanner = 'Canlılık doğrulaması başlatıldı.';
    });
  }

  void _observeLiveness(LivenessChallengeType step) {
    final session = _activeChallenge;
    if (session == null) return;
    try {
      final updated = _livenessController.verifyStep(session, step);
      setState(() {
        _activeChallenge = updated;
        if (updated.isPassed) {
          _lastSuccess = true;
          _statusBanner = 'Canlılık kontrolü başarıyla tamamlandı.';
        }
      });
    } catch (e) {
      setState(() {
        _lastSuccess = false;
        _statusBanner = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(pdksDashboardProvider.select((s) => s.branches));
    final docs = ref.watch(
      pdksDashboardProvider.select((s) => s.allPersonnelDocuments),
    );
    final enrolledIds = ref.watch(kioskAttendanceControllerProvider).listEnrolledEmployeeIds();
    final effectiveBranch = branches.where((b) => b.id == _selectedBranchId).firstOrNull ??
        (branches.isNotEmpty ? branches.first : null);
    final consentCount = docs
        .where((d) => d.category == PersonnelDocumentCategory.kvkkBiyometrikRiza)
        .map((d) => d.employeeId)
        .toSet()
        .length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _KioskPunchCard(
          branches: branches,
          selectedBranch: effectiveBranch,
          cardCtrl: _cardCtrl,
          pinCtrl: _pinCtrl,
          isBusy: _isBusy,
          lastSuccess: _lastSuccess,
          statusBanner: _statusBanner,
          onBranchChanged: (id) => setState(() => _selectedBranchId = id),
          onCheckIn: effectiveBranch == null
              ? null
              : () => _submitPunch(effectiveBranch.id, true),
          onCheckOut: effectiveBranch == null
              ? null
              : () => _submitPunch(effectiveBranch.id, false),
        ),
        const SizedBox(height: 16),
        _KioskKvkkSecurityCard(
          enrolledCount: enrolledIds.length,
          consentVerifiedCount: consentCount,
          activeChallenge: _activeChallenge,
          onStartChallenge: _startLivenessCheck,
          onSimulateStep: _observeLiveness,
        ),
      ],
    );
  }
}

class _KioskPunchCard extends StatelessWidget {
  final List<Branch> branches;
  final Branch? selectedBranch;
  final TextEditingController cardCtrl;
  final TextEditingController pinCtrl;
  final bool isBusy;
  final bool? lastSuccess;
  final String? statusBanner;
  final ValueChanged<int> onBranchChanged;
  final VoidCallback? onCheckIn;
  final VoidCallback? onCheckOut;

  const _KioskPunchCard({
    required this.branches,
    required this.selectedBranch,
    required this.cardCtrl,
    required this.pinCtrl,
    required this.isBusy,
    required this.lastSuccess,
    required this.statusBanner,
    required this.onBranchChanged,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final now = TimeOfDay.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.tablet_mac_rounded, color: Color(0xFF0284C7)),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Hasibu Tablet Kiosk Yoklama Terminali',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                timeStr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: pal.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (branches.isNotEmpty && selectedBranch != null)
            DropdownButtonFormField<int>(
              initialValue: selectedBranch!.id,
              decoration: const InputDecoration(labelText: 'Şube', isDense: true),
              items: [
                for (final b in branches)
                  DropdownMenuItem(value: b.id, child: Text('${b.name} (${b.code})')),
              ],
              onChanged: (v) {
                if (v != null) onBranchChanged(v);
              },
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('kiosk_card_field'),
                  controller: cardCtrl,
                  decoration: const InputDecoration(labelText: 'Kart / Sicil No', isDense: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const ValueKey('kiosk_pin_field'),
                  controller: pinCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Kişisel PIN', isDense: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('kiosk_checkin_button'),
                  onPressed: isBusy ? null : onCheckIn,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Giriş Yap'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('kiosk_checkout_button'),
                  onPressed: isBusy ? null : onCheckOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Çıkış Yap'),
                ),
              ),
            ],
          ),
          if (statusBanner != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: lastSuccess == true
                    ? const Color(0xFF059669).withValues(alpha: 0.12)
                    : lastSuccess == false
                        ? const Color(0xFFDC2626).withValues(alpha: 0.12)
                        : pal.subtle,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                statusBanner!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: pal.textPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KioskKvkkSecurityCard extends StatelessWidget {
  final int enrolledCount;
  final int consentVerifiedCount;
  final LivenessChallengeSession? activeChallenge;
  final VoidCallback onStartChallenge;
  final ValueChanged<LivenessChallengeType> onSimulateStep;

  const _KioskKvkkSecurityCard({
    required this.enrolledCount,
    required this.consentVerifiedCount,
    required this.activeChallenge,
    required this.onStartChallenge,
    required this.onSimulateStep,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final reqStep = activeChallenge?.currentRequiredStep;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_user_outlined, color: Color(0xFF059669)),
              SizedBox(width: 8),
              Text(
                'KVKK Biyometrik Kalkan & Canlılık Doğrulama',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Ham yüz fotoğrafı kaydedilmez. Şifreli AES-256-GCM şablon: $enrolledCount · KVKK açık rıza onaylı personel: $consentVerifiedCount',
            style: TextStyle(fontSize: 12, color: pal.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onStartChallenge,
                icon: const Icon(Icons.face_retouching_natural_rounded, size: 16),
                label: const Text('Canlılık Testi Başlat'),
              ),
              if (reqStep != null)
                FilledButton.tonal(
                  onPressed: () => onSimulateStep(reqStep),
                  child: Text('Adımı Doğrula: ${reqStep.instruction}'),
                ),
              if (activeChallenge?.isPassed == true)
                const Chip(label: Text('Canlılık Onaylandı')),
            ],
          ),
        ],
      ),
    );
  }
}
