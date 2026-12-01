import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class NavDestinationData {
  final String svgPath;
  final IconData fallbackIcon;
  final String label;

  const NavDestinationData({
    required this.svgPath,
    required this.fallbackIcon,
    required this.label,
  });
}

List<NavDestinationData> createNavDestinations(bool isTr) {
  return <NavDestinationData>[
    NavDestinationData(
      svgPath: 'assets/images/nav_panel.svg',
      fallbackIcon: Icons.home_rounded,
      label: isTr ? 'Ana Sayfa' : 'Home',
    ),
    NavDestinationData(
      svgPath: 'assets/images/nav_zikir.svg',
      fallbackIcon: Icons.fingerprint_rounded,
      label: isTr ? 'Zikir' : 'Dhikr',
    ),
    NavDestinationData(
      svgPath: 'assets/images/nav_irfan.svg',
      fallbackIcon: Icons.auto_awesome_rounded,
      label: isTr ? 'İrfan' : 'Irfan',
    ),
    NavDestinationData(
      svgPath: 'assets/images/nav_vakit.svg',
      fallbackIcon: Icons.access_time_filled_rounded,
      label: isTr ? 'Vakitler' : 'Prayers',
    ),
    NavDestinationData(
      svgPath: 'assets/images/nav_kuran.svg',
      fallbackIcon: Icons.menu_book_rounded,
      label: isTr ? 'Kur’ân' : 'Qur’an',
    ),
  ];
}

class AdaptiveFoldableNavRail extends StatelessWidget {
  final List<NavDestinationData> destinations;
  final int selectedIndex;
  final double railWidth;
  final bool isExtended;
  final Color navBg;
  final Color borderStroke;
  final Color activeColor;
  final Color inactiveColor;
  final Color primaryTextColor;
  final bool isDark;
  final ValueChanged<int> onSelect;

  const AdaptiveFoldableNavRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.railWidth,
    required this.isExtended,
    required this.navBg,
    required this.borderStroke,
    required this.activeColor,
    required this.inactiveColor,
    required this.primaryTextColor,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final mediaPadding = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        mediaPadding.left + 10,
        mediaPadding.top + 12,
        6,
        mediaPadding.bottom + 12,
      ),
      child: SizedBox(
        width: railWidth,
        child: Container(
          decoration: BoxDecoration(
            color: navBg,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: borderStroke, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.07),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 24).clamp(0.0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < destinations.length; i++) ...[
                      RailNavBarItem(
                        destination: destinations[i],
                        isSelected: selectedIndex == i,
                        isExtended: isExtended,
                        activeColor: activeColor,
                        inactiveColor: inactiveColor,
                        primaryTextColor: primaryTextColor,
                        onTap: () => onSelect(i),
                      ),
                      if (i < destinations.length - 1) const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RailNavBarItem extends StatelessWidget {
  final NavDestinationData destination;
  final bool isSelected;
  final bool isExtended;
  final Color activeColor;
  final Color inactiveColor;
  final Color primaryTextColor;
  final VoidCallback onTap;

  const RailNavBarItem({
    super.key,
    required this.destination,
    required this.isSelected,
    required this.isExtended,
    required this.activeColor,
    required this.inactiveColor,
    required this.primaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = isSelected ? activeColor : inactiveColor;
    final textColor = isSelected ? primaryTextColor : inactiveColor;

    return Tooltip(
      message: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 52,
            padding: EdgeInsets.symmetric(horizontal: isExtended ? 14 : 0),
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: isExtended
                ? Row(
                    children: [
                      _NavSvgIcon(
                        svgPath: destination.svgPath,
                        fallbackIcon: destination.fallbackIcon,
                        color: iconColor,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: AnimatedScale(
                      scale: isSelected ? 1.12 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: _NavSvgIcon(
                        svgPath: destination.svgPath,
                        fallbackIcon: destination.fallbackIcon,
                        color: iconColor,
                        size: 24,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class BottomNavBarItem extends StatelessWidget {
  final String svgPath;
  final IconData fallbackIcon;
  final String tooltip;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const BottomNavBarItem({
    super.key,
    required this.svgPath,
    required this.fallbackIcon,
    required this.tooltip,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? activeColor : inactiveColor;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          child: AnimatedScale(
            scale: isSelected ? 1.15 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _NavSvgIcon(
              svgPath: svgPath,
              fallbackIcon: fallbackIcon,
              color: color,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavSvgIcon extends StatelessWidget {
  final String svgPath;
  final IconData fallbackIcon;
  final Color color;
  final double size;

  const _NavSvgIcon({
    required this.svgPath,
    required this.fallbackIcon,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      svgPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      errorBuilder: (_, __, ___) => Icon(fallbackIcon, size: size, color: color),
    );
  }
}
