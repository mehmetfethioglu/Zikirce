import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Yeni oturum türü seçimi (Yerel Cihaz veya Google Bulut) alt penceresi.
class AccountSwitcherAddPickerSheet extends StatelessWidget {
  final VoidCallback onPickLocal;
  final VoidCallback onPickCloud;

  const AccountSwitcherAddPickerSheet({
    super.key,
    required this.onPickLocal,
    required this.onPickCloud,
  });

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onPickLocal,
    required VoidCallback onPickCloud,
  }) async {
    await showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AccountSwitcherAddPickerSheet(
        onPickLocal: () {
          Navigator.of(ctx).pop();
          onPickLocal();
        },
        onPickCloud: () {
          Navigator.of(ctx).pop();
          onPickCloud();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: colors.borderStroke),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            Text(
              'Oturum Türü Seçin',
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Her oturum tamamen izole veritabanı ve zikir geçmişine sahiptir.',
              style: TextStyle(
                color: colors.secondaryTextAlt,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            _AddSessionOptionTile(
              icon: Icons.person_add_alt_1_rounded,
              iconColor: colors.accent,
              title: 'Yerel Cihaz Oturumu',
              subtitle: 'İnternetsiz yeni bir profil ve isteğe bağlı PIN oluşturun.',
              onTap: onPickLocal,
            ),
            const SizedBox(height: 12),
            _AddSessionOptionTile(
              icon: Icons.cloud_queue_rounded,
              iconColor: const Color(0xFF4285F4),
              title: 'Google Bulut Hesabı',
              subtitle: 'Google Drive üzerinden senkronize edilen hesap ekleyin.',
              onTap: onPickCloud,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _AddSessionOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AddSessionOptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.borderStroke),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: colors.primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: colors.secondaryTextAlt,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: colors.tertiaryText,
            ),
          ],
        ),
      ),
    );
  }
}
