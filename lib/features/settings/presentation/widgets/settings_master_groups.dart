import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'settings_ios_list_kit.dart';

/// iOS 18 / HyperOS 2 Ayarlar ana liste satır veri modeli.
class SettingsMenuEntry {
  final IconData icon;
  final Color iconBgColor;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final String keywords;
  final VoidCallback onTap;

  const SettingsMenuEntry({
    required this.icon,
    required this.iconBgColor,
    required this.title,
    this.subtitle,
    this.trailingText,
    required this.keywords,
    required this.onTap,
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        (subtitle?.toLowerCase().contains(q) ?? false) ||
        keywords.toLowerCase().contains(q);
  }
}

class SettingsMenuGroup {
  final String sectionTitle;
  final List<SettingsMenuEntry> items;

  const SettingsMenuGroup({required this.sectionTitle, required this.items});
}

/// iOS / HyperOS arama çubuğu.
class SettingsSearchPill extends StatelessWidget {
  final TextEditingController controller;
  final String query;
  final AppThemeColors colors;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const SettingsSearchPill({
    super.key,
    required this.controller,
    required this.query,
    required this.colors,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.borderStroke.withValues(alpha: 0.7),
          width: 0.8,
        ),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(fontSize: 13.5, color: colors.primaryText),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(fontSize: 13.5, color: colors.secondaryTextAlt),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 19,
            color: colors.secondaryTextAlt,
          ),
          suffixIcon: query.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.cancel_rounded,
                    size: 17,
                    color: colors.secondaryTextAlt,
                  ),
                  onPressed: onClear,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}

/// Ayarlar ana sayfası üst Profil & Bulut kartı (Apple ID / Xiaomi Account tarzı).
class SettingsProfileHeroCard extends StatelessWidget {
  final String displayName;
  final String profileImage;
  final String subtitle;
  final bool isCloudConnected;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  const SettingsProfileHeroCard({
    super.key,
    required this.displayName,
    required this.profileImage,
    required this.subtitle,
    required this.isCloudConnected,
    required this.colors,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsGroupedCard(
      padding: EdgeInsets.zero,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.accent, width: 1.8),
                  ),
                  child: ClipOval(
                    child: SettingsAvatarImage(imagePath: profileImage),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName.trim().isNotEmpty
                            ? displayName
                            : (l10n.isTurkish ? 'Zikirce Kullanıcısı' : 'Zikirce User'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: colors.primaryText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.secondaryTextAlt,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isCloudConnected)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF34C759),
                      shape: BoxShape.circle,
                    ),
                  ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 21,
                  color: colors.secondaryTextAlt,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
