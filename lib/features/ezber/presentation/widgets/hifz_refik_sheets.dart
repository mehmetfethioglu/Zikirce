import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../domain/hifz_refik_models.dart';
import '../../providers/ezber_providers.dart';
import '../../providers/hifz_refik_provider.dart';
import 'hifz_refik_arz_sheet.dart';

/// Displays the user's live QR & `zikirce://refik?...` invite code for companions.
class HifzRefikQrSheet extends ConsumerStatefulWidget {
  const HifzRefikQrSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HifzRefikQrSheet(),
    );
  }

  @override
  ConsumerState<HifzRefikQrSheet> createState() => _HifzRefikQrSheetState();
}

class _HifzRefikQrSheetState extends ConsumerState<HifzRefikQrSheet> {
  final TextEditingController _nameController = TextEditingController();
  bool _syncedInitial = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A2420) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    final refikState = ref.watch(hifzRefikControllerProvider).valueOrNull ?? const HifzRefikState();
    final queue = ref.watch(hifzDailyQueueProvider).valueOrNull;

    if (!_syncedInitial) {
      _syncedInitial = true;
      _nameController.text = refikState.myDisplayName;
    }

    final uri = HifzRefikCodec.buildInviteUri(
      name: _nameController.text.trim().isEmpty ? refikState.myDisplayName : _nameController.text,
      role: HifzRefikRole.refik,
      currentPage: queue?.hamPageId ?? 582,
      memorizedCount: queue?.totalTrackedPages ?? 0,
      streakDays: queue?.hafizlikStreakDays ?? 0,
      retentionPercent: queue?.memoryHealthPercent ?? 100,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '🤝 Refik / Hoca Davet Kartım',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: primaryText),
            ),
            const SizedBox(height: 6),
            Text(
              'QR kodu okutarak veya bağlantıyı paylaşarak ders arkadaşınızı halkaya ekleyin.',
              style: TextStyle(fontSize: 12, color: secondaryText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              style: TextStyle(color: primaryText),
              decoration: InputDecoration(
                labelText: 'Görünen Adınız',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (val) => ref.read(hifzRefikControllerProvider.notifier).updateMyName(val),
            ),
            const SizedBox(height: 14),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF0D9488).withValues(alpha: 0.3)),
                ),
                child: QrImageView(data: uri, version: QrVersions.auto, size: 170),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: uri));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Davet kodu panoya kopyalandı.')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text('Kopyala'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      try {
                        await Share.share(
                          'Zikirce Hafızlık Refik Halkama katıl:\n$uri',
                          subject: 'Zikirce Refik Daveti',
                        );
                      } catch (_) {}
                    },
                    icon: const Icon(Icons.ios_share_rounded, size: 17),
                    label: const Text('Paylaş'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet allowing the user to add a Refik/Hoca via QR, invite URI, or manually.
class HifzAddRefikSheet extends ConsumerStatefulWidget {
  const HifzAddRefikSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HifzAddRefikSheet(),
    );
  }

  @override
  ConsumerState<HifzAddRefikSheet> createState() => _HifzAddRefikSheetState();
}

class _HifzAddRefikSheetState extends ConsumerState<HifzAddRefikSheet> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  HifzRefikRole _selectedRole = HifzRefikRole.refik;

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addFromCode() async {
    final parsed = HifzRefikCodec.parseInviteInput(_codeController.text);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geçerli bir zikirce://refik daveti bulunamadı.')),
      );
      return;
    }
    await ref.read(hifzRefikControllerProvider.notifier).addOrSyncMember(parsed);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _addManual() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    await ref.read(hifzRefikControllerProvider.notifier).addManualMember(
          name: name,
          role: _selectedRole,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _scanQr() async {
    final raw = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const HifzRefikQrScannerScreen()),
    );
    if (raw == null || !mounted) return;
    _codeController.text = raw;
    await _addFromCode();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A2420) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '➕ Refik veya Hoca Ekle',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: primaryText),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('refik_invite_code_input'),
              controller: _codeController,
              style: TextStyle(color: primaryText, fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Davet Kodu / Mesajı Yapıştır',
                hintText: 'zikirce://refik?n=...',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('refik_add_from_code_btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _addFromCode,
                    icon: const Icon(Icons.link_rounded, size: 17),
                    label: const Text('Koddan Ekle'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _scanQr,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 17),
                  label: const Text('QR Tara'),
                ),
              ],
            ),
            const Divider(height: 24),
            TextField(
              key: const Key('refik_manual_name_input'),
              controller: _nameController,
              style: TextStyle(color: primaryText, fontSize: 13.5),
              decoration: InputDecoration(
                labelText: 'Manuel Ad (Örn. Yusuf Hoca)',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: HifzRefikRole.values.map((role) {
                return ChoiceChip(
                  label: Text('${role.emoji} ${role.name.toUpperCase()}', style: const TextStyle(fontSize: 11)),
                  selected: _selectedRole == role,
                  onSelected: (_) => setState(() => _selectedRole = role),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              key: const Key('refik_add_manual_btn'),
              onPressed: _addManual,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Manuel Ekle'),
            ),
          ],
        ),
      ),
    );
  }
}
