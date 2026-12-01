import 'package:flutter/material.dart';

/// Page selection tab inside TalimSelectionBottomSheet.
class TalimSelectionPageTab extends StatelessWidget {
  final int currentPage;
  final String infoText;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final ValueChanged<int> onSetPage;
  final VoidCallback onSubmitPage;

  const TalimSelectionPageTab({
    super.key,
    required this.currentPage,
    required this.infoText,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onSetPage,
    required this.onSubmitPage,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _QuickPageChip(emoji: '📌', label: 'Fâtiha (1)', page: 1, bg: cardBg, stroke: borderStroke, textColor: primaryTextColor, onTap: () => onSetPage(1)),
                const SizedBox(width: 8),
                _QuickPageChip(emoji: '🌿', label: 'Yâsîn (440)', page: 440, bg: cardBg, stroke: borderStroke, textColor: primaryTextColor, onTap: () => onSetPage(440)),
                const SizedBox(width: 8),
                _QuickPageChip(emoji: '👑', label: 'Mülk (562)', page: 562, bg: cardBg, stroke: borderStroke, textColor: primaryTextColor, onTap: () => onSetPage(562)),
                const SizedBox(width: 8),
                _QuickPageChip(emoji: '✨', label: 'Nebe (582)', page: 582, bg: cardBg, stroke: borderStroke, textColor: primaryTextColor, onTap: () => onSetPage(582)),
                const SizedBox(width: 8),
                _QuickPageChip(emoji: '🎯', label: 'İhlâs (605)', page: 605, bg: cardBg, stroke: borderStroke, textColor: primaryTextColor, onTap: () => onSetPage(605)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _PageStepperSliderCard(
            currentPage: currentPage,
            infoText: infoText,
            modeColor: modeColor,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            onSetPage: onSetPage,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: modeColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              elevation: 4,
              shadowColor: modeColor.withValues(alpha: 0.4),
            ),
            onPressed: onSubmitPage,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Sayfa $currentPage Dinle & Başla', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(width: 8),
                const Icon(Icons.play_arrow_rounded, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageStepperSliderCard extends StatelessWidget {
  final int currentPage;
  final String infoText;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final ValueChanged<int> onSetPage;

  const _PageStepperSliderCard({
    required this.currentPage,
    required this.infoText,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onSetPage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(22), border: Border.all(color: borderStroke)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _PageStepIconButton(icon: Icons.remove_rounded, borderStroke: borderStroke, primaryTextColor: primaryTextColor, onTap: () => onSetPage(currentPage - 1)),
              Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('Sayfa ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: secondaryTextColor)),
                      Text('$currentPage', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: modeColor)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(infoText, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: secondaryTextColor)),
                ],
              ),
              _PageStepIconButton(icon: Icons.add_rounded, borderStroke: borderStroke, primaryTextColor: primaryTextColor, onTap: () => onSetPage(currentPage + 1)),
            ],
          ),
          const SizedBox(height: 18),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: modeColor,
              inactiveTrackColor: modeColor.withValues(alpha: 0.2),
              thumbColor: modeColor,
              overlayColor: modeColor.withValues(alpha: 0.15),
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
            ),
            child: Slider(value: currentPage.toDouble(), min: 1, max: 605, onChanged: (val) => onSetPage(val.round())),
          ),
        ],
      ),
    );
  }
}

class _PageStepIconButton extends StatelessWidget {
  final IconData icon;
  final Color borderStroke;
  final Color primaryTextColor;
  final VoidCallback onTap;

  const _PageStepIconButton({
    required this.icon,
    required this.borderStroke,
    required this.primaryTextColor,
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
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: borderStroke.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(14)),
          alignment: Alignment.center,
          child: Icon(icon, color: primaryTextColor, size: 22),
        ),
      ),
    );
  }
}

class _QuickPageChip extends StatelessWidget {
  final String emoji;
  final String label;
  final int page;
  final Color bg;
  final Color stroke;
  final Color textColor;
  final VoidCallback onTap;

  const _QuickPageChip({
    required this.emoji,
    required this.label,
    required this.page,
    required this.bg,
    required this.stroke,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: stroke)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor)),
            ],
          ),
        ),
      ),
    );
  }
}
