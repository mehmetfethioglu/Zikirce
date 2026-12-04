import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';

/// 20 saniyelik hızlı etkileşimli ilk deneyim (FTUE) mini vecizesi.
class OnboardingQuickPlayStep extends StatefulWidget {
  const OnboardingQuickPlayStep({super.key, this.onCompleted});

  final VoidCallback? onCompleted;

  @override
  State<OnboardingQuickPlayStep> createState() =>
      _OnboardingQuickPlayStepState();
}

class _OnboardingQuickPlayStepState extends State<OnboardingQuickPlayStep> {
  static const _blanks = [
    (
      answer: 'düşünür',
      clue: 'Tefekkür eder, zihninde değerlendirir',
      options: [
        ('ftue_opt_dusunur', 'düşünür'),
        ('ftue_opt_bekler', 'bekler'),
        ('ftue_opt_unutur', 'unutur'),
      ],
    ),
    (
      answer: 'lezzet',
      clue: 'Tat, manevi haz ve huzur',
      options: [
        ('ftue_opt_lezzet', 'lezzet'),
        ('ftue_opt_keder', 'keder'),
        ('ftue_opt_yorgunluk', 'yorgunluk'),
      ],
    ),
  ];

  int _step = 0;
  int _wrongAttempts = 0;
  bool _completed = false;
  String? _wrongFeedback;

  void _pick(String word) {
    if (_completed) return;
    final current = _blanks[_step];
    if (word != current.answer) {
      setState(() {
        _wrongAttempts += 1;
        _wrongFeedback = 'İpucuna bir göz at ve tekrar dene!';
      });
      return;
    }
    if (_step + 1 < _blanks.length) {
      setState(() {
        _step += 1;
        _wrongFeedback = null;
      });
      return;
    }
    setState(() {
      _completed = true;
      _wrongFeedback = null;
    });
    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final activeBlank = _blanks[_completed ? 1 : _step];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              decoration: BoxDecoration(
                color: palette.warmSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: palette.warm.withValues(alpha: 0.45)),
              ),
              child: Text(
                '20 SN HIZLI DENEME',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: palette.warm,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'İlk Vecizeni Tamamla',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          GameTactileCard(
            key: const Key('ftue_quick_play_card'),
            padding: const EdgeInsets.all(18),
            borderColor: _completed ? palette.accent : palette.inkOutline,
            borderRadius: 22,
            elevationDepth: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 19,
                      height: 1.5,
                      color: palette.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      const TextSpan(text: '“Güzel gören güzel '),
                      _slotSpan(
                        filled: _step >= 1 || _completed,
                        active: !_completed && _step == 0,
                        word: 'düşünür',
                        palette: palette,
                      ),
                      const TextSpan(text: '; güzel düşünen hayatından '),
                      _slotSpan(
                        filled: _completed,
                        active: !_completed && _step == 1,
                        word: 'lezzet',
                        palette: palette,
                      ),
                      const TextSpan(text: ' alır.”'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                if (!_completed) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'İpucu: ${activeBlank.clue}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                  ),
                  if (_wrongFeedback != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _wrongFeedback!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.coral,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (final (keyName, word) in activeBlank.options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton(
                        key: Key(keyName),
                        onPressed: () => _pick(word),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: palette.inkOutline, width: 1.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          word,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: palette.ink,
                          ),
                        ),
                      ),
                    ),
                ] else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.warmSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.warm),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Harika! İlk vecizeni çözdün ✨',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: palette.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _wrongAttempts == 0
                              ? 'İlk Ölçüm: %100 • Kâtip Adayı'
                              : 'İlk Ölçüm: %${(100 - _wrongAttempts * 15).clamp(55, 90)} • Cühelalıktan Hikmete',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: palette.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Külliyattaki yüzlerce vecizeyi kelime avıyla keşfedeceksin.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
        ],
      ),
    );
  }

  TextSpan _slotSpan({
    required bool filled,
    required bool active,
    required String word,
    required AppPalette palette,
  }) {
    if (filled) {
      return TextSpan(
        text: word,
        style: TextStyle(
          color: palette.accent,
          fontWeight: FontWeight.w800,
          decoration: TextDecoration.underline,
        ),
      );
    }
    return TextSpan(
      text: active ? '[  ?  ]' : '_____',
      style: TextStyle(
        color: active ? palette.coral : palette.inkMuted,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}
