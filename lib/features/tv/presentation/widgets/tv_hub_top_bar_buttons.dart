import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/tv_focusable.dart';

/// TV modundan çıkış yapan erişilebilir odaklanabilir üst bar düğmesi.
class TvHubExitButton extends StatelessWidget {
  final bool isDark;
  final double maxWidth;
  final bool isCompact;
  final VoidCallback onExit;

  const TvHubExitButton({
    super.key,
    required this.isDark,
    required this.maxWidth,
    required this.isCompact,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fullLabel = l10n.isTurkish ? 'TV Modundan Çık' : 'Exit TV Mode';
    final shortLabel = l10n.isTurkish ? 'TV Kapat' : 'Exit TV';
    final label = maxWidth < 360 ? shortLabel : fullLabel;
    final exitColor = isDark ? const Color(0xFFEF5350) : const Color(0xFFC62828);

    return Semantics(
      button: true,
      label: fullLabel,
      child: TvFocusable(
        key: const Key('tv_exit_button'),
        borderRadius: 14,
        onPressed: onExit,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 10 : 11,
            vertical: isCompact ? 7 : 8,
          ),
          decoration: BoxDecoration(
            color: exitColor.withValues(alpha: isDark ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: exitColor.withValues(alpha: 0.72),
              width: 1.3,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tv_off_rounded, size: isCompact ? 16 : 17, color: exitColor),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: isCompact ? 12 : 12.5,
                  fontWeight: FontWeight.w800,
                  color: exitColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 114 Sûre Fihristi penceresini açan üst bar düğmesi.
class TvHubSurahListButton extends StatelessWidget {
  final AppThemeColors colors;
  final double maxWidth;
  final bool isCompact;
  final VoidCallback onPressed;

  const TvHubSurahListButton({
    super.key,
    required this.colors,
    required this.maxWidth,
    required this.isCompact,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final label = maxWidth < 1080 ? '114 Sûre' : '114 Sûre Fihristi';
    return TvFocusable(
      borderRadius: 14,
      onPressed: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 10 : 11,
          vertical: isCompact ? 7 : 8,
        ),
        decoration: BoxDecoration(
          color: colors.pageBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.accent.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, size: isCompact ? 15 : 17, color: colors.accent),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: isCompact ? 12.0 : 12.5,
                fontWeight: FontWeight.w800,
                color: colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Google Drive bulut eşitleme / oturum düğmesi.
class TvHubCloudSyncButton extends StatelessWidget {
  final AppThemeColors colors;
  final CloudSyncState syncState;
  final bool isGoogleSignedIn;
  final String googleUserEmail;
  final bool isCompact;
  final VoidCallback onPressed;

  const TvHubCloudSyncButton({
    super.key,
    required this.colors,
    required this.syncState,
    required this.isGoogleSignedIn,
    required this.googleUserEmail,
    required this.isCompact,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isSyncing = syncState.status == CloudSyncStatus.checking ||
        syncState.status == CloudSyncStatus.syncing;
    final String cloudButtonLabel;
    if (isSyncing) {
      cloudButtonLabel = '⏳ Eşitleniyor...';
    } else if (isGoogleSignedIn) {
      final shortMail = googleUserEmail.contains('@')
          ? googleUserEmail.split('@').first
          : 'Bulut Bağlı';
      cloudButtonLabel = '☁️ $shortMail • Eşitle';
    } else {
      cloudButtonLabel = isCompact ? '☁️ Eşitle' : '☁️ Google ile Eşitle';
    }

    return TvFocusable(
      borderRadius: 14,
      onPressed: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 10 : 11,
          vertical: isCompact ? 7 : 8,
        ),
        decoration: BoxDecoration(
          color: isGoogleSignedIn ? colors.accent.withValues(alpha: 0.14) : colors.accent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.accent),
        ),
        child: Text(
          cloudButtonLabel,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: isCompact ? 12 : 12.5,
            fontWeight: FontWeight.w800,
            color: isGoogleSignedIn ? colors.accent : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// TV temaları (Zümrüt Yeşil, Açık Krem, Kahve Gece) arasında geçiş düğmesi.
class TvHubThemeButton extends StatelessWidget {
  final AppThemeColors colors;
  final String themeKey;
  final bool isCompact;
  final VoidCallback onPressed;

  const TvHubThemeButton({
    super.key,
    required this.colors,
    required this.themeKey,
    required this.isCompact,
    required this.onPressed,
  });

  static String resolveThemeLabel(String key) {
    switch (key) {
      case AppThemeKeys.creamLight:
        return 'Açık Krem';
      case AppThemeKeys.dark:
      case AppThemeKeys.oledBlack:
        return 'Kahve Gece';
      default:
        return 'Zümrüt Yeşil';
    }
  }

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      borderRadius: 14,
      onPressed: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 10 : 11,
          vertical: isCompact ? 7 : 8,
        ),
        decoration: BoxDecoration(
          color: colors.pageBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.borderStroke),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.palette_outlined, size: isCompact ? 15 : 17, color: colors.accent),
            const SizedBox(width: 6),
            Text(
              resolveThemeLabel(themeKey),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: isCompact ? 12 : 12.5,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
