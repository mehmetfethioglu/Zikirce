import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/household_sync_models.dart';
import '../../domain/household_sync_service.dart';

/// Bottom sheet for creating, joining, syncing, or leaving a shared Kilerce household.
class HouseholdSyncSheet extends StatefulWidget {
  const HouseholdSyncSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HouseholdSyncSheet(),
    );
  }

  @override
  State<HouseholdSyncSheet> createState() => _HouseholdSyncSheetState();
}

class _HouseholdSyncSheetState extends State<HouseholdSyncSheet> {
  final TextEditingController _houseNameCtrl = TextEditingController(text: 'Bizim Mutfak');
  final TextEditingController _displayNameCtrl = TextEditingController();
  final TextEditingController _inviteCodeCtrl = TextEditingController();
  bool _joinMode = false;

  @override
  void dispose() {
    _houseNameCtrl.dispose();
    _displayNameCtrl.dispose();
    _inviteCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    final res = await HouseholdSyncService.instance.createHousehold(
      name: _houseNameCtrl.text,
      displayName: _displayNameCtrl.text.trim().isEmpty ? 'Ev Sahibi' : _displayNameCtrl.text.trim(),
    );
    if (!mounted || res == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message), backgroundColor: AppColors.primaryEmerald),
    );
  }

  Future<void> _handleJoin() async {
    final res = await HouseholdSyncService.instance.joinHousehold(
      inviteCode: _inviteCodeCtrl.text,
      displayName: _displayNameCtrl.text.trim().isEmpty ? 'Ev Üyesi' : _displayNameCtrl.text.trim(),
    );
    if (!mounted || res == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message), backgroundColor: AppColors.primaryEmerald),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: ValueListenableBuilder<HouseholdSyncState>(
        valueListenable: HouseholdSyncService.instance,
        builder: (context, state, _) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetTopBar(onClose: () => Navigator.of(context).pop()),
              if (state.statusMessage != null) ...[
                const SizedBox(height: 8),
                _StatusFeedbackBanner(message: state.statusMessage!, isError: state.isError),
              ],
              const SizedBox(height: 14),
              if (state.household == null)
                _UnlinkedSetupForm(
                  joinMode: _joinMode,
                  isBusy: state.isSyncing,
                  houseNameCtrl: _houseNameCtrl,
                  displayNameCtrl: _displayNameCtrl,
                  inviteCodeCtrl: _inviteCodeCtrl,
                  onModeChanged: (join) => setState(() => _joinMode = join),
                  onCreate: _handleCreate,
                  onJoin: _handleJoin,
                )
              else
                _LinkedHouseholdView(
                  household: state.household!,
                  isBusy: state.isSyncing,
                  onSync: () => HouseholdSyncService.instance.syncNow(),
                  onLeave: () async {
                    await HouseholdSyncService.instance.leaveHousehold();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SheetTopBar extends StatelessWidget {
  final VoidCallback onClose;

  const _SheetTopBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.home_work_rounded, color: AppColors.primaryEmerald, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Ortak Ev Kileri & Alışveriş Listesi',
            style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton(onPressed: onClose, icon: const Icon(Icons.close_rounded)),
      ],
    );
  }
}

class _StatusFeedbackBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _StatusFeedbackBanner({required this.message, required this.isError});

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.dangerRed : AppColors.primaryEmerald;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(message, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _UnlinkedSetupForm extends StatelessWidget {
  final bool joinMode;
  final bool isBusy;
  final TextEditingController houseNameCtrl;
  final TextEditingController displayNameCtrl;
  final TextEditingController inviteCodeCtrl;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  const _UnlinkedSetupForm({
    required this.joinMode,
    required this.isBusy,
    required this.houseNameCtrl,
    required this.displayNameCtrl,
    required this.inviteCodeCtrl,
    required this.onModeChanged,
    required this.onCreate,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                selected: !joinMode,
                label: const Center(child: Text('Yeni Ev Kur')),
                onSelected: (_) => onModeChanged(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ChoiceChip(
                selected: joinMode,
                label: const Center(child: Text('Davet Koduyla Katıl')),
                onSelected: (_) => onModeChanged(true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: displayNameCtrl,
          decoration: const InputDecoration(
            labelText: 'Adın (Ev içinde görünen isim)',
            hintText: 'Örn: Zeynep',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        if (!joinMode)
          TextField(
            controller: houseNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Ev Adı',
              hintText: 'Örn: Bizim Mutfak',
              border: OutlineInputBorder(),
            ),
          )
        else
          TextField(
            controller: inviteCodeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: '6 Haneli Davet Kodu',
              hintText: 'Örn: A7K9P2',
              border: OutlineInputBorder(),
            ),
          ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: isBusy ? null : (joinMode ? onJoin : onCreate),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(joinMode ? Icons.login_rounded : Icons.add_home_work_rounded),
            label: Text(
              isBusy ? 'Bağlanıyor...' : (joinMode ? 'Eve Katıl ve Eşitle' : 'Ortak Evi Kur'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinkedHouseholdView extends StatelessWidget {
  final HouseholdInfo household;
  final bool isBusy;
  final VoidCallback onSync;
  final VoidCallback onLeave;

  const _LinkedHouseholdView({
    required this.household,
    required this.isBusy,
    required this.onSync,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryEmerald.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(household.name, style: TextStyle(color: context.textPrimaryColor, fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Davet Kodu: ${household.inviteCode}', style: const TextStyle(color: AppColors.primaryEmerald, fontSize: 14, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Kodu Kopyala',
                icon: const Icon(Icons.copy_rounded, color: AppColors.primaryEmerald),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: household.inviteCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Davet kodu panoya kopyalandı.')),
                  );
                },
              ),
              IconButton(
                tooltip: 'Daveti Paylaş',
                icon: const Icon(Icons.share_rounded, color: AppColors.primaryEmerald),
                onPressed: () => Share.share(
                  'Kilerce ortak ev kilerimize katıl! Ev: ${household.name} · Davet Kodu: ${household.inviteCode}',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (household.members.isNotEmpty) ...[
          Text('Ev Üyeleri (${household.members.length})', style: TextStyle(color: context.textPrimaryColor, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: household.members
                .map((m) => Chip(
                      avatar: Icon(m.role == 'owner' ? Icons.star_rounded : Icons.person_outline_rounded, size: 16, color: AppColors.primaryEmerald),
                      label: Text(m.displayName, style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 14),
        ],
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isBusy ? null : onSync,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white),
                icon: const Icon(Icons.sync_rounded),
                label: Text(isBusy ? 'Eşitleniyor...' : 'Şimdi Eşitle'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: isBusy ? null : onLeave,
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.dangerRed, side: const BorderSide(color: AppColors.dangerRed)),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Ayrıl'),
            ),
          ],
        ),
      ],
    );
  }
}
