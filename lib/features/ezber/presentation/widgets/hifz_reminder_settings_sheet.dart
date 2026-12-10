import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../data/hifz_notification_service.dart';
import '../../providers/ezber_providers.dart';

/// Bottom sheet configuring morning Ham, evening review, and fading-memory alerts.
class HifzReminderSettingsSheet extends ConsumerStatefulWidget {
  final HifzReminderSettings? initialSettingsOverride;

  const HifzReminderSettingsSheet({super.key, this.initialSettingsOverride});

  static Future<void> show(BuildContext context) {
    HapticService.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HifzReminderSettingsSheet(),
    );
  }

  @override
  ConsumerState<HifzReminderSettingsSheet> createState() =>
      _HifzReminderSettingsSheetState();
}

class _HifzReminderSettingsSheetState
    extends ConsumerState<HifzReminderSettingsSheet> {
  HifzReminderSettings _settings = const HifzReminderSettings();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialSettingsOverride != null) {
      _settings = widget.initialSettingsOverride!;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final sessionId = ref.read(activeSessionProvider).id;
    final loaded = await HifzNotificationService.loadSettings(sessionId);
    if (!mounted) return;
    setState(() {
      _settings = loaded;
      _loading = false;
    });
  }

  Future<void> _pickTime({required bool isMorning}) async {
    final current = isMorning ? _settings.morningTime : _settings.eveningTime;
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: (int.tryParse(parts.first) ?? (isMorning ? 6 : 20)).clamp(0, 23),
      minute: (parts.length > 1 ? int.tryParse(parts[1]) : 30) ?? 30,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _settings = isMorning
          ? _settings.copyWith(morningTime: formatted)
          : _settings.copyWith(eveningTime: formatted);
    });
  }

  Future<void> _save() async {
    HapticService.roundCompleted();
    final sessionId = ref.read(activeSessionProvider).id;
    final queue = ref.read(hifzDailyQueueProvider).valueOrNull;
    await HifzNotificationService.saveAndSchedule(
      sessionId: sessionId,
      settings: _settings,
      queue: queue,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A2420) : Colors.white;
    final surfaceBg = isDark ? const Color(0xFF23302B) : const Color(0xFFF3F8F5);
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    final accent = isDark ? const Color(0xFF3EA388) : const Color(0xFF2D7D76);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: _loading
            ? SizedBox(height: 180, child: Center(child: CircularProgressIndicator(color: accent)))
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '🔔 Akıllı Hafızlık Hatırlatıcıları',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: primaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Seher ham dersi, akşam tekrarı ve unutma riski koruması',
                    style: TextStyle(fontSize: 11.5, color: secondaryText),
                  ),
                  const SizedBox(height: 14),
                  _ReminderSwitchTile(
                    key: const Key('hifz_morning_switch'),
                    title: '🌅 Seher / Sabah Ham Ders',
                    subtitle: 'Saat: ${_settings.morningTime}',
                    value: _settings.isMorningEnabled,
                    surfaceBg: surfaceBg,
                    accent: accent,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                    onChanged: (v) => setState(() => _settings = _settings.copyWith(isMorningEnabled: v)),
                    onTapTime: () => _pickTime(isMorning: true),
                  ),
                  const SizedBox(height: 8),
                  _ReminderSwitchTile(
                    key: const Key('hifz_evening_switch'),
                    title: '🌙 Akşam Pişmiş & Has Tekrarı',
                    subtitle: 'Saat: ${_settings.eveningTime}',
                    value: _settings.isEveningEnabled,
                    surfaceBg: surfaceBg,
                    accent: accent,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                    onChanged: (v) => setState(() => _settings = _settings.copyWith(isEveningEnabled: v)),
                    onTapTime: () => _pickTime(isMorning: false),
                  ),
                  const SizedBox(height: 8),
                  _ReminderSwitchTile(
                    key: const Key('hifz_fading_switch'),
                    title: '🛡️ Unutma Riski Uyarısı',
                    subtitle: 'Hafıza %85 altına düşen sayfalar için 14:00 uyarısı',
                    value: _settings.isFadingAlertEnabled,
                    surfaceBg: surfaceBg,
                    accent: accent,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                    onChanged: (v) => setState(() => _settings = _settings.copyWith(isFadingAlertEnabled: v)),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    key: const Key('hifz_reminder_save_btn'),
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Kaydet & Bildirimleri Planla', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ReminderSwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final Color surfaceBg;
  final Color accent;
  final Color primaryText;
  final Color secondaryText;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTapTime;

  const _ReminderSwitchTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.surfaceBg,
    required this.accent,
    required this.primaryText,
    required this.secondaryText,
    required this.onChanged,
    this.onTapTime,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTapTime,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryText)),
                  const SizedBox(height: 2),
                  Text(
                    onTapTime != null ? '$subtitle (saat değiştir)' : subtitle,
                    style: TextStyle(fontSize: 11, color: secondaryText),
                  ),
                ],
              ),
            ),
          ),
          Switch.adaptive(value: value, activeThumbColor: accent, onChanged: onChanged),
        ],
      ),
    );
  }
}
