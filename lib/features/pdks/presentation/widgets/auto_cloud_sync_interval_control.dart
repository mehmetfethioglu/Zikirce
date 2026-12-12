import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/services/cloud_auto_sync_coordinator.dart';
import 'hasibu_theme_palette.dart';

/// Kullanıcıdan 1-1440 dakika aralığında özel senkronizasyon süresi alan diyalog.
Future<int?> showCustomCloudSyncIntervalDialog(
  BuildContext context, {
  required int initialMinutes,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _CustomSyncIntervalDialog(
      initialMinutes: CloudSyncIntervalPresets.normalize(initialMinutes),
    ),
  );
}

class _CustomSyncIntervalDialog extends StatefulWidget {
  final int initialMinutes;

  const _CustomSyncIntervalDialog({required this.initialMinutes});

  @override
  State<_CustomSyncIntervalDialog> createState() =>
      _CustomSyncIntervalDialogState();
}

class _CustomSyncIntervalDialogState extends State<_CustomSyncIntervalDialog> {
  late final TextEditingController _ctrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialMinutes.toString());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_ctrl.text.trim());
    if (parsed == null ||
        parsed < CloudSyncIntervalPresets.minMinutes ||
        parsed > CloudSyncIntervalPresets.maxMinutes) {
      setState(
        () => _errorText = '1 ile 1440 dakika arasında bir değer girin.',
      );
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Özel Kontrol Sıklığı'),
      content: SizedBox(
        width: 320,
        child: TextField(
          key: const ValueKey('field_custom_cloud_interval_minutes'),
          controller: _ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: InputDecoration(
            labelText: 'Kontrol / Yedekleme Aralığı (Dakika)',
            hintText: 'Örn: 12',
            suffixText: 'dk',
            errorText: _errorText,
            helperText: 'En az 1 dk, en fazla 1440 dk (24 saat)',
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          key: const ValueKey('btn_save_custom_cloud_interval'),
          onPressed: _submit,
          child: const Text('Uygula'),
        ),
      ],
    );
  }
}

/// Ayarlar hızlı kartı üzerinde Otomatik Senkronizasyon anahtarı ve açıkken hemen yanında kontrol sıklığı seçicisi.
class AutoCloudSyncInlineControl extends StatelessWidget {
  final bool enabled;
  final int minutes;
  final ValueChanged<bool> onToggleEnabled;
  final ValueChanged<int> onIntervalChanged;

  const AutoCloudSyncInlineControl({
    super.key,
    required this.enabled,
    required this.minutes,
    required this.onToggleEnabled,
    required this.onIntervalChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final normalized = CloudSyncIntervalPresets.normalize(minutes);
    final options = CloudSyncIntervalPresets.optionsWithCurrent(normalized);

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Switch(
          key: const ValueKey('quick_switch_auto_cloud_backup'),
          value: enabled,
          onChanged: onToggleEnabled,
        ),
        Text(
          enabled
              ? 'Otomatik Senkronizasyon'
              : 'Otomatik Senkronizasyon Kapalı',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: pal.textSecondary,
          ),
        ),
        if (enabled)
          PopupMenuButton<int>(
            key: const ValueKey('quick_dropdown_auto_cloud_interval'),
            tooltip: 'Bulut kontrol sıklığını ayarla',
            initialValue: normalized,
            onSelected: (val) async {
              if (val == -1) {
                final custom = await showCustomCloudSyncIntervalDialog(
                  context,
                  initialMinutes: normalized,
                );
                if (custom != null) onIntervalChanged(custom);
                return;
              }
              onIntervalChanged(CloudSyncIntervalPresets.normalize(val));
            },
            itemBuilder: (_) => <PopupMenuEntry<int>>[
              for (final mins in options)
                PopupMenuItem<int>(
                  value: mins,
                  child: Row(
                    children: [
                      Icon(
                        mins == normalized
                            ? Icons.check_rounded
                            : Icons.schedule_rounded,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          CloudSyncIntervalPresets.formatMinutes(mins),
                        ),
                      ),
                    ],
                  ),
                ),
              const PopupMenuDivider(),
              const PopupMenuItem<int>(
                value: -1,
                child: Row(
                  children: [
                    Icon(Icons.edit_calendar_rounded, size: 16),
                    SizedBox(width: 8),
                    Expanded(child: Text('Özel süre belirle...')),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: pal.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule_rounded, size: 15, color: pal.accent),
                  const SizedBox(width: 5),
                  Text(
                    'Her ${CloudSyncIntervalPresets.formatMinutes(normalized, compact: true)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pal.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: pal.textSecondary,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Bulut Yedekleme Merkezi içindeki ayrıntılı otomatik senkronizasyon ve kontrol sıklığı denetimleri.
class AutoCloudSyncCenterControls extends StatelessWidget {
  final bool enabled;
  final int minutes;
  final bool syncOnChange;
  final ValueChanged<bool> onToggleEnabled;
  final ValueChanged<int> onIntervalChanged;
  final ValueChanged<bool> onToggleSyncOnChange;

  const AutoCloudSyncCenterControls({
    super.key,
    required this.enabled,
    required this.minutes,
    required this.syncOnChange,
    required this.onToggleEnabled,
    required this.onIntervalChanged,
    required this.onToggleSyncOnChange,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final normalized = CloudSyncIntervalPresets.normalize(minutes);
    final options = CloudSyncIntervalPresets.optionsWithCurrent(normalized);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Otomatik Bulut Senkronizasyonu',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: pal.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        SwitchListTile(
          key: const ValueKey('switch_auto_cloud_backup'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: enabled,
          onChanged: onToggleEnabled,
          title: const Text(
            'Otomatik Bulut Senkronizasyonu',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            'Açılışta ve belirlenen sıklıkta buluttaki güncel verileri otomatik çeker; yerel değişiklikleri şifreli yedekler.',
            style: TextStyle(fontSize: 11, color: pal.textSecondary),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: KeyedSubtree(
                key: const ValueKey('dropdown_auto_cloud_interval'),
                child: DropdownButtonFormField<int>(
                  key: ValueKey<int>(normalized),
                  initialValue: normalized,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Kontrol & Senkronizasyon Sıklığı',
                    prefixIcon: Icon(Icons.schedule_rounded, size: 18),
                  ),
                  items: [
                    for (final mins in options)
                      DropdownMenuItem<int>(
                        value: mins,
                        child: Text(
                          CloudSyncIntervalPresets.formatMinutes(mins),
                        ),
                      ),
                  ],
                  onChanged: enabled
                      ? (val) {
                          if (val != null) onIntervalChanged(val);
                        }
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              key: const ValueKey('btn_custom_cloud_interval'),
              onPressed: enabled
                  ? () async {
                      final custom = await showCustomCloudSyncIntervalDialog(
                        context,
                        initialMinutes: normalized,
                      );
                      if (custom != null) onIntervalChanged(custom);
                    }
                  : null,
              icon: const Icon(Icons.edit_calendar_rounded, size: 16),
              label: const Text('Özel'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SwitchListTile(
          key: const ValueKey('switch_auto_cloud_on_change'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: syncOnChange,
          onChanged: enabled ? onToggleSyncOnChange : null,
          title: const Text(
            'Veri değiştikçe anında otomatik yedekle',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            'Personel, vardiya, hareket veya izin kaydı sonrası buluta anlık gönderir.',
            style: TextStyle(fontSize: 11, color: pal.textSecondary),
          ),
        ),
      ],
    );
  }
}
