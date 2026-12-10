import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:share_plus/share_plus.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../domain/hifz_refik_models.dart';
import '../../providers/hifz_refik_provider.dart';

/// Bottom sheet to log & share a page recitation check-in (Arz) with a chosen companion.
class HifzSendArzSheet extends ConsumerStatefulWidget {
  final HifzRefikMember member;
  final int initialPage;
  final double? accuracyPercent;

  const HifzSendArzSheet({
    super.key,
    required this.member,
    required this.initialPage,
    this.accuracyPercent,
  });

  static Future<void> show(
    BuildContext context, {
    required HifzRefikMember member,
    required int initialPage,
    double? accuracyPercent,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HifzSendArzSheet(
        member: member,
        initialPage: initialPage,
        accuracyPercent: accuracyPercent,
      ),
    );
  }

  @override
  ConsumerState<HifzSendArzSheet> createState() => _HifzSendArzSheetState();
}

class _HifzSendArzSheetState extends ConsumerState<HifzSendArzSheet> {
  late final TextEditingController _pageController;
  final TextEditingController _noteController = TextEditingController();
  String _stageLabel = HifzStage.ham.label;

  @override
  void initState() {
    super.initState();
    _pageController = TextEditingController(text: widget.initialPage.toString());
  }

  @override
  void dispose() {
    _pageController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final page = (int.tryParse(_pageController.text.trim()) ?? widget.initialPage).clamp(1, 604);
    final note = _noteController.text.trim();
    final refikState = ref.read(hifzRefikControllerProvider).valueOrNull ?? const HifzRefikState();

    final session = HifzArzSession(
      id: 'arz_${DateTime.now().microsecondsSinceEpoch}',
      refikId: widget.member.id,
      refikName: widget.member.name,
      pageNumber: page,
      stageLabel: _stageLabel,
      accuracyPercent: widget.accuracyPercent,
      note: note,
      createdAt: DateTime.now(),
    );

    await ref.read(hifzRefikControllerProvider.notifier).logArzSession(session);
    final shareMsg = HifzRefikCodec.buildArzShareText(
      senderName: refikState.myDisplayName,
      refikName: widget.member.name,
      pageNumber: page,
      stageLabel: _stageLabel,
      accuracyPercent: widget.accuracyPercent,
      note: note,
    );
    if (mounted) Navigator.of(context).pop();
    Share.share(shareMsg, subject: 'Hafızlık Ders Dinletme (Arz)').then(
      (_) {},
      onError: (_) {},
    );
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
              '🎙️ ${widget.member.name} ile Ders Dinlet (Arz)',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: primaryText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pageController,
              keyboardType: TextInputType.number,
              style: TextStyle(color: primaryText),
              decoration: InputDecoration(
                labelText: 'Sayfa (1-604)',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: ['Ham', 'Pişmiş', 'Has'].map((label) {
                return ChoiceChip(
                  label: Text(label, style: const TextStyle(fontSize: 12)),
                  selected: _stageLabel == label,
                  onSelected: (_) => setState(() => _stageLabel = label),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              style: TextStyle(color: primaryText, fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Hoca / Refik Notu (İsteğe bağlı)',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              key: const Key('refik_send_arz_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded, size: 17),
              label: const Text('Dinletme Paylaş & Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Camera QR scanner returning scanned `zikirce://refik?...` payload.
class HifzRefikQrScannerScreen extends StatefulWidget {
  const HifzRefikQrScannerScreen({super.key});

  @override
  State<HifzRefikQrScannerScreen> createState() => _HifzRefikQrScannerScreenState();
}

class _HifzRefikQrScannerScreenState extends State<HifzRefikQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('Refik QR Tara')),
      body: MobileScanner(
        controller: _controller,
        onDetect: (capture) {
          if (_handled) return;
          for (final code in capture.barcodes) {
            final raw = code.rawValue;
            if (raw != null && raw.contains('zikirce://refik')) {
              _handled = true;
              Navigator.of(context).pop(raw);
              break;
            }
          }
        },
      ),
    );
  }
}
