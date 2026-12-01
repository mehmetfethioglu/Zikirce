import 'package:flutter/material.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/session_avatar_widget.dart';

class SessionInfoBanner extends StatelessWidget {
  const SessionInfoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: colors.accent, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Zikirce üzerinde birden fazla yerel veya Google bulut oturumu açabilirsiniz. Her oturumun verileri tamamen izole tutulur.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: colors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SessionProfileTileCard extends StatelessWidget {
  final UserSession session;
  final bool isActive;
  final bool canDelete;
  final VoidCallback onSwitch;
  final VoidCallback onEdit;
  final VoidCallback onPinAction;
  final VoidCallback onGoogleAction;
  final VoidCallback onDelete;

  const SessionProfileTileCard({
    super.key,
    required this.session,
    required this.isActive,
    required this.canDelete,
    required this.onSwitch,
    required this.onEdit,
    required this.onPinAction,
    required this.onGoogleAction,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isActive ? colors.accent : colors.borderStroke,
          width: isActive ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(22)),
              onTap: isActive ? null : onSwitch,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _SessionProfileHeaderRow(
                  session: session,
                  isActive: isActive,
                  onSwitch: onSwitch,
                ),
              ),
            ),
          ),
          Divider(
            height: 1,
            color: colors.borderStroke.withValues(alpha: 0.5),
          ),
          _SessionProfileActionsRow(
            session: session,
            canDelete: canDelete,
            onEdit: onEdit,
            onPinAction: onPinAction,
            onGoogleAction: onGoogleAction,
            onDelete: onDelete,
          ),
        ],
      ),
    );
  }
}

class _SessionProfileHeaderRow extends StatelessWidget {
  final UserSession session;
  final bool isActive;
  final VoidCallback onSwitch;

  const _SessionProfileHeaderRow({
    required this.session,
    required this.isActive,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? colors.accent : colors.borderStroke,
              width: 2,
            ),
          ),
          child: ClipOval(
            child: SessionAvatarWidget(avatarPath: session.avatar, size: 52),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      session.displayName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _SessionStatusBadge(isActive: isActive, onSwitch: onSwitch),
                ],
              ),
              const SizedBox(height: 4),
              if (session.isCloud && session.email != null)
                Row(
                  children: [
                    const Icon(
                      Icons.cloud_done_rounded,
                      size: 14,
                      color: Colors.blueAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      session.email!,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  'Yerel Profil',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.secondaryTextAlt,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionStatusBadge extends StatelessWidget {
  final bool isActive;
  final VoidCallback onSwitch;

  const _SessionStatusBadge({required this.isActive, required this.onSwitch});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (isActive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: colors.accent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'Aktif',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: onSwitch,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: colors.accent.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.accent.withValues(alpha: 0.4)),
        ),
        child: Text(
          'Geçiş Yap',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: colors.accent,
          ),
        ),
      ),
    );
  }
}

class _SessionProfileActionsRow extends StatelessWidget {
  final UserSession session;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onPinAction;
  final VoidCallback onGoogleAction;
  final VoidCallback onDelete;

  const _SessionProfileActionsRow({
    required this.session,
    required this.canDelete,
    required this.onEdit,
    required this.onPinAction,
    required this.onGoogleAction,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          TextButton.icon(
            onPressed: onEdit,
            icon: Icon(
              Icons.edit_outlined,
              size: 16,
              color: colors.primaryText,
            ),
            label: Text(
              'Düzenle',
              style: TextStyle(fontSize: 12, color: colors.primaryText),
            ),
          ),
          TextButton.icon(
            onPressed: onPinAction,
            icon: Icon(
              session.hasPin ? Icons.lock_rounded : Icons.lock_open_rounded,
              size: 16,
              color: session.hasPin ? colors.accent : colors.secondaryTextAlt,
            ),
            label: Text(
              session.hasPin ? 'PIN Değiştir' : 'PIN Ekle',
              style: TextStyle(
                fontSize: 12,
                color: session.hasPin ? colors.accent : colors.secondaryTextAlt,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onGoogleAction,
            icon: Icon(
              session.isCloud
                  ? Icons.cloud_off_rounded
                  : Icons.cloud_upload_outlined,
              size: 16,
              color:
                  session.isCloud ? Colors.blueAccent : colors.secondaryTextAlt,
            ),
            label: Text(
              session.isCloud ? 'Bulut' : 'Bulut Bağla',
              style: TextStyle(
                fontSize: 12,
                color: session.isCloud
                    ? Colors.blueAccent
                    : colors.secondaryTextAlt,
              ),
            ),
          ),
          if (canDelete)
            IconButton(
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: Colors.redAccent,
              ),
              tooltip: 'Profili Sil',
            ),
        ],
      ),
    );
  }
}
