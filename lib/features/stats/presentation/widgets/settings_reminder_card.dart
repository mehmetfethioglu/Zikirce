import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/player_progress.dart';
import '../../../progress/state/progress_controller.dart';

/// Settings card configuring the single daily gentle lantern reminder hour.
class SettingsReminderCard extends StatelessWidget {
  const SettingsReminderCard({
    super.key,
    required this.progress,
    required this.controller,
  });

  final PlayerProgress progress;
  final ProgressController controller;

  static const List<int> _hours = [9, 13, 20, 22];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      elevationDepth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Kandil Hatırlatması',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
            ),
            subtitle: const Text(
              'Günde en fazla 1 nazik hatırlatma',
              style: TextStyle(fontSize: 12),
            ),
            value: progress.dailyReminderEnabled,
            onChanged: (v) => controller.setDailyReminder(enabled: v),
          ),
          if (progress.dailyReminderEnabled) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final h in _hours)
                  ChoiceChip(
                    label: Text('${h.toString().padLeft(2, '0')}:00'),
                    selected: progress.dailyReminderHour == h,
                    selectedColor: palette.accentSoft,
                    onSelected: (_) => controller.setDailyReminder(hour: h),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
