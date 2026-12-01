import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_colors.dart';
import '../../data/settings_avatar_storage.dart';

/// iOS 18 / HyperOS 2 tarzı tam sayfa ayar detay iskelesi.
class SettingsDetailScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  const SettingsDetailScaffold({
    super.key,
    required this.title,
    required this.children,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        backgroundColor: colors.pageBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: colors.primaryText,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: colors.primaryText,
            letterSpacing: -0.2,
          ),
        ),
        actions: actions,
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// iOS / HyperOS grup başlık etiketi.
class SettingsSectionLabel extends StatelessWidget {
  final String title;
  final Color? color;

  const SettingsSectionLabel({
    super.key,
    required this.title,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.secondaryTextAlt;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 7),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: c,
        ),
      ),
    );
  }
}

/// İçe gömülü yuvarlatılmış grup konteyneri (satırlar arası ince ayraçlı).
class SettingsGroupedCard extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  const SettingsGroupedCard({
    super.key,
    required this.children,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.borderStroke.withValues(alpha: 0.65),
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1 && padding == null)
              Divider(
                height: 1,
                thickness: 0.6,
                indent: 58,
                color: colors.borderStroke.withValues(alpha: 0.5),
              ),
          ],
        ],
      ),
    );
  }
}

/// Renkli squircle ikon rozetli modern ayar yönlendirme satırı.
class SettingsNavigationTile extends StatelessWidget {
  final IconData icon;
  final Color iconBgColor;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Widget? trailingBadge;
  final VoidCallback onTap;

  const SettingsNavigationTile({
    super.key,
    required this.icon,
    required this.iconBgColor,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.trailingBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            _SquircleIconBadge(icon: icon, bgColor: iconBgColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryText,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingBadge != null) ...[
              trailingBadge!,
              const SizedBox(width: 6),
            ] else if (trailingText != null && trailingText!.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 115),
                child: Text(
                  trailingText!,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.secondaryTextAlt,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: colors.secondaryTextAlt.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anahtar (Switch) içeren iOS/HyperOS tarzı ayar satırı.
class SettingsSwitchTile extends StatelessWidget {
  final IconData? icon;
  final Color? iconBgColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? trailingExtra;

  const SettingsSwitchTile({
    super.key,
    this.icon,
    this.iconBgColor,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.trailingExtra,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            _SquircleIconBadge(
              icon: icon!,
              bgColor: iconBgColor ?? colors.accent,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.28,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailingExtra != null) ...[
            const SizedBox(width: 8),
            trailingExtra!,
          ],
          const SizedBox(width: 6),
          Switch(
            value: value,
            activeTrackColor: colors.accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SquircleIconBadge extends StatelessWidget {
  final IconData icon;
  final Color bgColor;

  const _SquircleIconBadge({required this.icon, required this.bgColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: 18, color: Colors.white),
    );
  }
}

/// Profil fotoğrafı (yerel dosya veya asset) güvenli render bileşeni.
class SettingsAvatarImage extends StatelessWidget {
  final String imagePath;

  const SettingsAvatarImage({super.key, required this.imagePath});

  @override
  Widget build(BuildContext context) {
    if (isLocalAvatarPath(imagePath)) {
      return Image.file(
        File(imagePath),
        fit: BoxFit.cover,
        cacheWidth: 160,
        cacheHeight: 160,
        errorBuilder: (_, __, ___) =>
            const Center(child: Text('👤', style: TextStyle(fontSize: 28))),
      );
    }
    return Image.asset(
      imagePath,
      fit: BoxFit.cover,
      cacheWidth: 160,
      cacheHeight: 160,
      errorBuilder: (_, __, ___) =>
          const Center(child: Text('👤', style: TextStyle(fontSize: 28))),
    );
  }
}
