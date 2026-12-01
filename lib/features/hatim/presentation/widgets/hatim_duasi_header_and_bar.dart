import 'package:flutter/material.dart';
import '../../data/hatim_duasi_data.dart';

class HatimDuasiTopHeader extends StatelessWidget {
  final String? hatimTitle;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldColor;
  final ValueChanged<double> onChangeFontScale;
  final VoidCallback onClose;

  const HatimDuasiTopHeader({
    super.key,
    required this.hatimTitle,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.goldColor,
    required this.onChangeFontScale,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 12, 8),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF165241), Color(0xFF0E382C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
              ),
            ),
            alignment: Alignment.center,
            child: const Text('🤲', style: TextStyle(fontSize: 21)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  HatimDuasiData.turkishTitle,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: primaryTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  hatimTitle != null
                      ? '$hatimTitle • Hatm-i Şerif Duası'
                      : 'Zikirce içi ve harici tüm hatimler için',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: goldColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _HatimDuasiFontControls(
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            goldColor: goldColor,
            onChangeFontScale: onChangeFontScale,
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.close_rounded, color: secondaryTextColor),
            tooltip: 'Kapat',
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _HatimDuasiFontControls extends StatelessWidget {
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color goldColor;
  final ValueChanged<double> onChangeFontScale;

  const _HatimDuasiFontControls({
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.goldColor,
    required this.onChangeFontScale,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderStroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => onChangeFontScale(-0.1),
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: Text(
                'A-',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
            ),
          ),
          Container(width: 1, height: 18, color: borderStroke),
          InkWell(
            onTap: () => onChangeFontScale(0.1),
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: Text(
                'A+',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: goldColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HatimDuasiBottomActionBar extends StatelessWidget {
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color goldColor;
  final Color emeraldColor;
  final VoidCallback onCopy;
  final VoidCallback? onRestartHatim;
  final VoidCallback onCompleteWithAmin;

  const HatimDuasiBottomActionBar({
    super.key,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.goldColor,
    required this.emeraldColor,
    required this.onCopy,
    required this.onRestartHatim,
    required this.onCompleteWithAmin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(top: BorderSide(color: borderStroke)),
      ),
      child: Row(
        children: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryTextColor,
              side: BorderSide(color: borderStroke),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onCopy,
            icon: Icon(Icons.copy_rounded, size: 17, color: goldColor),
            label: const Text(
              'Kopyala',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
          ),
          if (onRestartHatim != null) ...[
            const SizedBox(width: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: emeraldColor,
                side: BorderSide(color: emeraldColor.withValues(alpha: 0.45)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                onRestartHatim?.call();
              },
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text(
                'Yeniden Oku',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
            ),
          ],
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF165241),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: onCompleteWithAmin,
              icon: const Text('🤲', style: TextStyle(fontSize: 16)),
              label: const Text(
                'Âmin • Duayı Tamamla',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
