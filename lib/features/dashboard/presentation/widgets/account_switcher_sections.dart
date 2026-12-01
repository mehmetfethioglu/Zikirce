import 'package:flutter/material.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/session_avatar_widget.dart';

export 'account_switcher_add_picker_sheet.dart'
    show AccountSwitcherAddPickerSheet;

/// Oturum değiştirici alt pencere üst başlığı ve yönet butonu.
class AccountSwitcherHeader extends StatelessWidget {
  final VoidCallback onManage;

  const AccountSwitcherHeader({super.key, required this.onManage});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.tertiaryText.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hesaplar & Oturumlar',
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Geçiş yapmak istediğiniz profili seçin',
                  style: TextStyle(
                    color: colors.secondaryTextAlt,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: onManage,
              icon: Icon(
                Icons.settings_outlined,
                size: 18,
                color: colors.accent,
              ),
              label: Text(
                'Yönet',
                style: TextStyle(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Hesaplar listesi içinde tekil oturum kartı.
class AccountSwitcherSessionTile extends StatelessWidget {
  final UserSession session;
  final bool isActive;
  final VoidCallback onTap;

  const AccountSwitcherSessionTile({
    super.key,
    required this.session,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: isActive
          ? colors.accent.withValues(alpha: 0.10)
          : colors.cardBackground,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isActive
                  ? colors.accent.withValues(alpha: 0.5)
                  : colors.borderStroke,
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              SessionAvatarWidget(
                avatarPath: session.avatar,
                size: 46,
                border: isActive
                    ? Border.all(color: colors.accent, width: 2)
                    : Border.all(color: colors.borderStroke),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SessionTileMeta(session: session),
              ),
              const SizedBox(width: 8),
              if (session.hasPin)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 17,
                    color: colors.tertiaryText,
                  ),
                ),
              if (isActive)
                Icon(
                  Icons.check_circle_rounded,
                  color: colors.accent,
                  size: 22,
                )
              else
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  color: colors.tertiaryText.withValues(alpha: 0.5),
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionTileMeta extends StatelessWidget {
  final UserSession session;

  const _SessionTileMeta({required this.session});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final subtitle = session.isCloud
        ? (session.email ?? 'Google Bulut Hesabı')
        : 'Yerel Cihaz Profili';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                session.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.primaryText,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (session.isCloud) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.cloud_done_rounded,
                size: 14,
                color: colors.accent,
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colors.secondaryTextAlt,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
