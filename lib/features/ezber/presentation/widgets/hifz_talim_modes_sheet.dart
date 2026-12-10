import 'package:flutter/material.dart';

/// 4 Pekiştirme Talimi modunu tek alt-çekmece içinde sunan sade seçici.
class HifzTalimModesSheet extends StatelessWidget {
  final ValueChanged<String> onSelectMode;

  const HifzTalimModesSheet({
    super.key,
    required this.onSelectMode,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onSelectMode,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HifzTalimModesSheet(onSelectMode: onSelectMode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1C2722) : Colors.white;
    final borderStroke = isDark ? const Color(0xFF2C3C35) : const Color(0xFFDCE7E3);
    final primaryText = isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA89888) : const Color(0xFF506861);

    const items = [
      (
        modeKey: 'Yazarak',
        emoji: '🧩',
        title: 'Kelime Bulmaca',
        subtitle: 'Dizilim & Sıralama',
        color: Color(0xFF10B981),
      ),
      (
        modeKey: 'Bosluk',
        emoji: '✍️',
        title: 'Boşluk Doldurma',
        subtitle: 'Dikkat & Hafıza',
        color: Color(0xFFF59E0B),
      ),
      (
        modeKey: 'Baglama',
        emoji: '🔗',
        title: 'Sonraki Ayeti Bulma',
        subtitle: 'Ayet Sonu & Ulama',
        color: Color(0xFF0284C7),
      ),
      (
        modeKey: 'Talim',
        emoji: '🎙️',
        title: 'Seslendirme & Tilavet',
        subtitle: 'Dinle & Tekrar Et',
        color: Color(0xFFA855F7),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: borderStroke),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: borderStroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Pekiştirme Talimi',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Çalışmak istediğiniz talim modunu seçin',
              style: TextStyle(fontSize: 12.5, color: secondaryText),
            ),
            const SizedBox(height: 14),
            for (int i = 0; i < items.length; i++) ...[
              _TalimModeRow(
                emoji: items[i].emoji,
                title: items[i].title,
                subtitle: items[i].subtitle,
                color: items[i].color,
                primaryText: primaryText,
                secondaryText: secondaryText,
                borderStroke: borderStroke,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectMode(items[i].modeKey);
                },
              ),
              if (i < items.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _TalimModeRow extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final Color primaryText;
  final Color secondaryText;
  final Color borderStroke;
  final VoidCallback onTap;

  const _TalimModeRow({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.primaryText,
    required this.secondaryText,
    required this.borderStroke,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderStroke),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 11.5, color: secondaryText),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
