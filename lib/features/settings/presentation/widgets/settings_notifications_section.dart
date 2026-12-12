import 'package:flutter/material.dart';
import '../../../../core/services/locale_controller.dart';
import '../../../../core/theme/app_theme.dart';
import 'settings_common_widgets.dart';

/// Appearance and warm-toned notification controls section in Kilerce settings.
class SettingsNotificationsSection extends StatelessWidget {
  final bool notificationsAllowed;
  final bool morningMenuRemindersEnabled;
  final bool sktRemindersEnabled;
  final String formattedMorningTime;
  final VoidCallback onRequestPermission;
  final ValueChanged<bool> onToggleMorningMenu;
  final VoidCallback onPickMorningTime;
  final ValueChanged<bool> onToggleSkt;
  final VoidCallback onSendTestNotification;

  const SettingsNotificationsSection({
    super.key,
    required this.notificationsAllowed,
    required this.morningMenuRemindersEnabled,
    required this.sktRemindersEnabled,
    required this.formattedMorningTime,
    required this.onRequestPermission,
    required this.onToggleMorningMenu,
    required this.onPickMorningTime,
    required this.onToggleSkt,
    required this.onSendTestNotification,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SettingsSectionHeader('Görünüm & Bildirimler'),
        const SizedBox(height: 8),
        SettingsGroupCard(
          children: [
            if (!notificationsAllowed)
              _NotificationPermissionBanner(onRequestPermission: onRequestPermission),
            const _ThemeSelectorTile(),
            const _LanguageSelectorTile(),
            _NotificationSwitchTile(
              icon: Icons.wb_sunny_outlined,
              iconColor: AppColors.primaryEmerald,
              title: 'Sabah Menü Asistanı',
              subtitle:
                  'Bugünkü menüde eksik varsa sabah $formattedMorningTime\'da nazikçe haber ver',
              value: morningMenuRemindersEnabled,
              onChanged: onToggleMorningMenu,
            ),
            if (morningMenuRemindersEnabled)
              SettingsNavTile(
                icon: Icons.schedule_rounded,
                color: AppColors.primaryMint,
                title: 'Sabah Hatırlatma Saati',
                subtitle: formattedMorningTime,
                onTap: onPickMorningTime,
              ),
            _NotificationSwitchTile(
              icon: Icons.notifications_active_rounded,
              iconColor: AppColors.cautionGold,
              title: 'Tazelik & İsraf Hatırlatıcısı',
              subtitle:
                  'Dolaptaki ürünler tazeliğini kaybetmeden her gün nazikçe hatırlat',
              value: sktRemindersEnabled,
              onChanged: onToggleSkt,
            ),
            SettingsNavTile(
              icon: Icons.send_rounded,
              color: AppColors.primaryEmerald,
              title: 'Örnek Bildirim Gönder',
              subtitle: 'Kilerce bildirimlerinin nasıl göründüğünü hemen dene',
              onTap: onSendTestNotification,
            ),
          ],
        ),
      ],
    );
  }
}

class _NotificationPermissionBanner extends StatelessWidget {
  final VoidCallback onRequestPermission;

  const _NotificationPermissionBanner({required this.onRequestPermission});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: AppColors.cautionGold.withValues(alpha: 0.12),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_off_outlined,
            color: AppColors.cautionGold,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Bildirimler kapalı. Menü ve tazelik hatırlatmaları için izin verebilirsin.',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onRequestPermission,
            child: const Text(
              'İzin Ver',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeSelectorTile extends StatelessWidget {
  const _ThemeSelectorTile();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Uygulama Teması',
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController.instance,
            builder: (context, mode, _) {
              return SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Açık')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Koyu')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      ThemeController.instance.setThemeMode(selection.first);
                    }
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LanguageSelectorTile extends StatelessWidget {
  const _LanguageSelectorTile();

  static const _options = [
    ('', 'Sistem'),
    ('tr', 'Türkçe'),
    ('en', 'English'),
    ('de', 'Deutsch'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Uygulama Dili',
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<Locale?>(
            valueListenable: LocaleController.instance,
            builder: (context, activeLocale, _) {
              final activeCode = activeLocale?.languageCode ?? '';
              return Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _options.map((entry) {
                  final code = entry.$1;
                  final label = entry.$2;
                  return ChoiceChip(
                    label: Text(label),
                    selected: activeCode == code,
                    onSelected: (selected) {
                      if (selected) {
                        LocaleController.instance.setLanguageCode(code);
                      }
                    },
                  );
                }).toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _NotificationSwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _NotificationSwitchTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      activeThumbColor: AppColors.primaryEmerald,
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: context.textPrimaryColor,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: context.textSecondaryColor,
          fontSize: 11.5,
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}
