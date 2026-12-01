import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/battery_optimization_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../data/settings_avatar_storage.dart';
import '../../providers/settings_provider.dart';

/// Profil fotoğrafı ve hazır avatar seçim alt çekmecesi.
void showSettingsAvatarSelectionSheet(
  BuildContext context,
  WidgetRef ref,
  AppThemeColors colors,
) {
  final l10n = context.l10n;
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AvatarPickerSheetBody(
      colors: colors,
      l10n: l10n,
      onPickBuiltIn: (av) {
        ref.read(userSettingsProvider.notifier).setUserProfileImage(av);
        Navigator.of(ctx).pop();
      },
      onPickFromDevice: () async {
        Navigator.of(ctx).pop();
        await _pickAvatarFromDevice(context, ref, l10n);
      },
    ),
  );
}

Future<void> _pickAvatarFromDevice(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
) async {
  try {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = result?.files.single.path;
    if (path == null) return;
    final targetPath = await copyCustomAvatarToDocuments(path);
    await ref.read(userSettingsProvider.notifier).setUserProfileImage(targetPath);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.isTurkish
                ? '✅ Profil fotoğrafı başarıyla güncellendi!'
                : '✅ Profile photo updated successfully!',
          ),
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fotoğraf seçme hatası: $e')),
      );
    }
  }
}

class _AvatarPickerSheetBody extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final ValueChanged<String> onPickBuiltIn;
  final VoidCallback onPickFromDevice;

  const _AvatarPickerSheetBody({
    required this.colors,
    required this.l10n,
    required this.onPickBuiltIn,
    required this.onPickFromDevice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                  color: colors.borderStroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.translate('Settings_PickAvatar'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: kBuiltInSettingAvatars.map((av) {
                return GestureDetector(
                  onTap: () => onPickBuiltIn(av),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.accent, width: 2),
                    ),
                    child: ClipOval(
                      child: Image.asset(av, fit: BoxFit.cover, cacheWidth: 160, cacheHeight: 160),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.photo_library_rounded, size: 18),
                label: Text(
                  l10n.translate('Settings_PickFromDevice'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: onPickFromDevice,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fıkıh kitaplığı özet modalı.
void showSettingsFiqhLibraryModal(BuildContext context, AppThemeColors colors) {
  final l10n = context.l10n;
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                decoration: BoxDecoration(color: colors.borderStroke, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('📚', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Text(l10n.settingsFiqhLibrary, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primaryText)),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              l10n.isTurkish
                  ? 'Namaz, zikir, oruç ve Kur\'an tilaveti ile ilgili temel İslam fıkhı kuralları ve Diyanet fetvaları kitaplığına doğrudan erişebilirsiniz.'
                  : 'Access fundamental Islamic fiqh rules and fatwas on prayer, dhikr, fasting, and Quran recitation.',
              style: TextStyle(fontSize: 13.5, height: 1.4, color: colors.secondaryTextAlt),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.commonClose, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Pil optimizasyonu / HyperOS & Xiaomi arka plan izinleri rehber modalı.
void showSettingsBatteryOptimizationModal(BuildContext context, AppThemeColors colors) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BatteryGuideSheetBody(colors: colors, l10n: context.l10n),
  );
}

class _BatteryGuideSheetBody extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const _BatteryGuideSheetBody({required this.colors, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: colors.borderStroke, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)])),
                child: const Center(child: Text('🔋', style: TextStyle(fontSize: 26))),
              ),
              const SizedBox(height: 12),
              Text(l10n.translate('Settings_BatteryGuideTitle'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colors.primaryText), textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(l10n.translate('Settings_BatteryGuideDesc'), style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt, height: 1.3), textAlign: TextAlign.center),
              const SizedBox(height: 18),
              _BatteryStepButton(icon: '🚀', label: l10n.translate('Settings_BatteryStep1'), bgColor: const Color(0xFF2563EB), onPressed: () => _openStep(context, BatteryOptimizationService.openAutoStart, l10n.isTurkish ? 'Ayarlar açılamadı, lütfen Güvenlik uygulamasından Otomatik Başlatma\'yı açın.' : 'Settings could not be opened, please enable Auto-Start in Security app.')),
              const SizedBox(height: 10),
              _BatteryStepButton(icon: '🔋', label: l10n.translate('Settings_BatteryStep2'), bgColor: const Color(0xFF10B981), onPressed: () => _openStep(context, BatteryOptimizationService.openBatterySaverNoRestrictions, l10n.isTurkish ? 'Ayarlar açılamadı, lütfen Pil Tasarrufu\'nu Kısıtlama Yok olarak ayarlayın.' : 'Settings could not be opened, please set Battery Saver to No Restrictions.')),
              const SizedBox(height: 10),
              _BatteryStepButton(icon: '⏰', label: l10n.isTurkish ? '3. Adım: Alarmlar ve Hatırlatıcılar İzni' : 'Step 3: Alarms & Reminders Permission', bgColor: const Color(0xFF8B5CF6), onPressed: () => BatteryOptimizationService.openExactAlarmSettings()),
              const SizedBox(height: 10),
              _BatteryStepButton(icon: '📱', label: l10n.isTurkish ? '4. Adım: HyperOS / MIUI İzinleri' : 'Step 4: HyperOS / MIUI Permissions', bgColor: const Color(0xFFEA580C), onPressed: () => BatteryOptimizationService.openAppPermissions()),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: colors.primaryText, side: BorderSide(color: colors.borderStroke), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  icon: const Text('🔔', style: TextStyle(fontSize: 14)),
                  label: Text(l10n.translate('Settings_BatteryStep3'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                  onPressed: () => BatteryOptimizationService.openNotificationSettings(),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonClose, style: TextStyle(color: colors.secondaryTextAlt, fontWeight: FontWeight.w600, fontSize: 13))),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openStep(BuildContext ctx, Future<bool> Function() action, String fallbackMsg) async {
    final ok = await action();
    if (!ok && ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(fallbackMsg)));
    }
  }
}

class _BatteryStepButton extends StatelessWidget {
  final String icon;
  final String label;
  final Color bgColor;
  final VoidCallback onPressed;

  const _BatteryStepButton({required this.icon, required this.label, required this.bgColor, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(backgroundColor: bgColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        icon: Text(icon, style: const TextStyle(fontSize: 15)),
        label: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
        onPressed: onPressed,
      ),
    );
  }
}
