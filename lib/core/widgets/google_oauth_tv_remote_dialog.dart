import 'package:flutter/material.dart';
import 'tv_focusable.dart';

class GoogleOAuthTvRemoteDialog extends StatefulWidget {
  final Color bgColor;
  final Color textColor;
  final Color accentColor;
  final bool isDark;

  const GoogleOAuthTvRemoteDialog({
    super.key,
    required this.bgColor,
    required this.textColor,
    required this.accentColor,
    required this.isDark,
  });

  @override
  State<GoogleOAuthTvRemoteDialog> createState() =>
      _GoogleOAuthTvRemoteDialogState();
}

class _GoogleOAuthTvRemoteDialogState extends State<GoogleOAuthTvRemoteDialog> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFD4AF37), width: 1.4),
      ),
      title: Row(
        children: [
          const Icon(Icons.keyboard_alt_rounded, color: Color(0xFFD4AF37)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'TV Kumanda Klavyesi (E-posta veya Şifre)',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: widget.textColor,
              ),
            ),
          ),
        ],
      ),
      content: _TvRemoteDialogBody(
        textController: _textController,
        textColor: widget.textColor,
        accentColor: widget.accentColor,
        isDark: widget.isDark,
      ),
      actions: [
        TvFocusable(
          borderRadius: 12,
          onPressed: () => Navigator.of(context).pop(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              'İptal',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: widget.textColor.withValues(alpha: 0.75),
              ),
            ),
          ),
        ),
        TvFocusable(
          borderRadius: 12,
          onPressed: () => Navigator.of(context).pop(_textController.text),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: widget.accentColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '✅ Yaz ve İleri\'ye Bas (OK)',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TvRemoteDialogBody extends StatelessWidget {
  final TextEditingController textController;
  final Color textColor;
  final Color accentColor;
  final bool isDark;

  const _TvRemoteDialogBody({
    required this.textController,
    required this.textColor,
    required this.accentColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 520,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ekrandaki kutuya Google e-posta adresinizi veya şifrenizi yazıp "Yaz ve İleri\'ye Bas" butonuna tıklayın:',
            style: TextStyle(
              fontSize: 13,
              color: textColor.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: textController,
            autofocus: true,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
            decoration: InputDecoration(
              hintText: 'ornek@gmail.com veya şifreniz...',
              filled: true,
              fillColor:
                  isDark ? const Color(0xFF161310) : const Color(0xFFECF3F0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: accentColor),
              ),
            ),
            onSubmitted: (val) => Navigator.of(context).pop(val),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final suffix in ['@gmail.com', '@hotmail.com', '@outlook.com'])
                TvFocusable(
                  borderRadius: 10,
                  onPressed: () {
                    final current = textController.text.trim();
                    if (!current.contains('@')) {
                      textController.text = '$current$suffix';
                    }
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      '+ $suffix',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
              TvFocusable(
                borderRadius: 10,
                onPressed: () => textController.clear(),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Temizle',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
