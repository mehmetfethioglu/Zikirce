import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

class ExchangeSheetHeader extends StatelessWidget {
  final int selectedTab;
  final VoidCallback onClose;

  const ExchangeSheetHeader({
    super.key,
    required this.selectedTab,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    return Column(
      children: [
        Center(
          child: Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: colors.borderStroke,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF59E0B), Color(0xFF0284C7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  selectedTab == 0 ? '🪙➔💎' : '💎➔🛡️',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTr ? 'Hazine ve Takas' : 'Treasury & Exchange',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    selectedTab == 0
                        ? (isTr
                            ? 'Altınlarınızı değerli elmaslara dönüştürün'
                            : 'Convert gold to diamonds')
                        : (isTr
                            ? 'Elmas ile seri koruyucu kalkan edinin'
                            : 'Get streak protection shields with diamonds'),
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.close_rounded, color: colors.secondaryTextAlt),
              onPressed: onClose,
            ),
          ],
        ),
      ],
    );
  }
}

class ExchangeTabSwitcher extends StatelessWidget {
  final int selectedTab;
  final ValueChanged<int> onSelectTab;

  const ExchangeTabSwitcher({
    super.key,
    required this.selectedTab,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          _ExchangeTabPill(
            emoji: '🪙➔💎',
            label: isTr ? 'Altın ➔ Elmas' : 'Gold ➔ Diamond',
            selected: selectedTab == 0,
            activeBg: const Color(0xFF0284C7),
            onTap: () => onSelectTab(0),
          ),
          const SizedBox(width: 4),
          _ExchangeTabPill(
            emoji: '💎➔🛡️',
            label: isTr ? 'Elmas ➔ Kalkan' : 'Diamond ➔ Shield',
            selected: selectedTab == 1,
            activeBg: const Color(0xFF059669),
            onTap: () => onSelectTab(1),
          ),
        ],
      ),
    );
  }
}

class _ExchangeTabPill extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final Color activeBg;
  final VoidCallback onTap;

  const _ExchangeTabPill({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : colors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExchangeBalancesBar extends StatelessWidget {
  final int goldCount;
  final int diamondsCount;
  final int shieldCount;

  const ExchangeBalancesBar({
    super.key,
    required this.goldCount,
    required this.diamondsCount,
    required this.shieldCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BalanceItem(
            emoji: '🪙',
            label: isTr ? 'Altın' : 'Gold',
            value: goldCount,
            valueColor: const Color(0xFFD97706),
          ),
          Container(height: 26, width: 1, color: colors.borderStroke),
          _BalanceItem(
            emoji: '💎',
            label: isTr ? 'Elmas' : 'Diamond',
            value: diamondsCount,
            valueColor: const Color(0xFF0284C7),
          ),
          Container(height: 26, width: 1, color: colors.borderStroke),
          _BalanceItem(
            emoji: '🛡️',
            label: isTr ? 'Kalkan' : 'Shield',
            value: shieldCount,
            valueColor: const Color(0xFF059669),
          ),
        ],
      ),
    );
  }
}

class _BalanceItem extends StatelessWidget {
  final String emoji;
  final String label;
  final int value;
  final Color valueColor;

  const _BalanceItem({
    required this.emoji,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 17)),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 10, color: colors.secondaryTextAlt),
            ),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ExchangeRateBanner extends StatelessWidget {
  final int selectedTab;

  const ExchangeRateBanner({super.key, required this.selectedTab});

  @override
  Widget build(BuildContext context) {
    final isTr = context.l10n.isTurkish;
    final tint = selectedTab == 0
        ? const Color(0xFF0284C7)
        : const Color(0xFF059669);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tint.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline_rounded, size: 14, color: tint),
          const SizedBox(width: 6),
          Text(
            selectedTab == 0
                ? (isTr
                    ? '5 Altın (🪙) = 1 Elmas (💎)'
                    : '5 Gold (🪙) = 1 Diamond (💎)')
                : (isTr
                    ? '5 Elmas (💎) = 1 Kalkan (🛡️)'
                    : '5 Diamonds (💎) = 1 Shield (🛡️)'),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: tint,
            ),
          ),
        ],
      ),
    );
  }
}
