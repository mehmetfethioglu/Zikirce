import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/challenge_invite.dart';

/// Arkadaştan gelen meydan okuma kodu veya bağlantısını çözen diyalog.
Future<ChallengeInvite?> showChallengeCodeDialog(BuildContext context) {
  return showDialog<ChallengeInvite>(
    context: context,
    builder: (ctx) => const _ChallengeCodeDialog(),
  );
}

class _ChallengeCodeDialog extends StatefulWidget {
  const _ChallengeCodeDialog();

  @override
  State<_ChallengeCodeDialog> createState() => _ChallengeCodeDialogState();
}

class _ChallengeCodeDialogState extends State<_ChallengeCodeDialog> {
  final TextEditingController _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = ChallengeInvite.tryParse(_ctrl.text);
    if (parsed == null) {
      setState(
        () => _error = 'Geçerli bir kod (örn. CUHELA-20261204-0-180) veya link gir.',
      );
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AlertDialog(
      title: const Text('Meydan Okuma Kodu'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Arkadaşının paylaştığı kodu veya linki yapıştır, harfi harfine aynı 27 soruyla yarış!',
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            autofocus: true,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'CUHELA-20261204-0-250',
              errorText: _error,
              prefixIcon: Icon(Icons.link_rounded, color: palette.accent),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        TactileGameButton(
          compact: true,
          color: palette.accent,
          icon: Icons.sports_score_rounded,
          label: 'Düelloya Başla',
          onPressed: _submit,
        ),
      ],
    );
  }
}
