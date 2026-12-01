import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/religious_calendar_models.dart';

/// Günlük Ramazan çetelesi: Oruç (Tutuldu / Mazeretli->Kaza), Teravih, Mukabele ve İftar duası.
class RamadanDailyChecklistCard extends StatelessWidget {
  final RamadanDayLog log;
  final int mukabeleCuz;
  final bool showIftarDua;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<RamadanFastStatus> onSelectFastStatus;
  final VoidCallback onToggleTeravih;
  final VoidCallback onShowTeravihGuide;
  final VoidCallback onToggleMukabele;
  final VoidCallback onOpenMukabele;
  final VoidCallback onToggleIftarDua;

  const RamadanDailyChecklistCard({
    super.key,
    required this.log,
    required this.mukabeleCuz,
    required this.showIftarDua,
    required this.isTr,
    required this.colors,
    required this.onSelectFastStatus,
    required this.onToggleTeravih,
    required this.onShowTeravihGuide,
    required this.onToggleMukabele,
    required this.onOpenMukabele,
    required this.onToggleIftarDua,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isTr ? 'Günlük Ramazan Çetelesi' : 'Daily Ramadan Tracker',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          _FastStatusRow(
            selectedStatus: log.fastStatus,
            isTr: isTr,
            colors: colors,
            onSelect: onSelectFastStatus,
          ),
          CheckboxListTile(
            value: log.teravihDone,
            onChanged: (_) => onToggleTeravih(),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: colors.accent,
            title: Text(
              isTr ? 'Teravih Namazı Kılındı' : 'Tarawih Prayer Completed',
              style: TextStyle(fontSize: 12.5, color: colors.primaryText),
            ),
            secondary: IconButton(
              onPressed: onShowTeravihGuide,
              icon: Icon(Icons.info_outline, size: 18, color: colors.accent),
            ),
          ),
          CheckboxListTile(
            value: log.mukabeleDone,
            onChanged: (_) => onToggleMukabele(),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: colors.accent,
            title: Text(
              isTr
                  ? 'Mukabele / $mukabeleCuz. Cüz Okundu'
                  : 'Mukabele / Juz $mukabeleCuz Read',
              style: TextStyle(fontSize: 12.5, color: colors.primaryText),
            ),
            secondary: TextButton(
              onPressed: onOpenMukabele,
              child: Text(isTr ? 'Aç' : 'Open'),
            ),
          ),
          _IftarDuaExpander(
            expanded: showIftarDua,
            isTr: isTr,
            colors: colors,
            onToggle: onToggleIftarDua,
          ),
        ],
      ),
    );
  }
}

class _FastStatusRow extends StatelessWidget {
  final RamadanFastStatus selectedStatus;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<RamadanFastStatus> onSelect;

  const _FastStatusRow({
    required this.selectedStatus,
    required this.isTr,
    required this.colors,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          isTr ? 'Oruç:' : 'Fast:',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: colors.primaryText,
          ),
        ),
        for (final st in RamadanFastStatus.values)
          ChoiceChip(
            label: Text(switch (st) {
              RamadanFastStatus.none => '—',
              RamadanFastStatus.fasted => isTr ? 'Tutuldu' : 'Fasted',
              RamadanFastStatus.excused => isTr ? 'Mazeretli' : 'Excused',
            }),
            selected: selectedStatus == st,
            selectedColor: st == RamadanFastStatus.excused
                ? const Color(0xFFD4A574)
                : const Color(0xFF10B981),
            visualDensity: VisualDensity.compact,
            labelStyle: TextStyle(
              fontSize: 11,
              color: selectedStatus == st ? Colors.white : colors.primaryText,
            ),
            onSelected: (_) => onSelect(st),
          ),
      ],
    );
  }
}

class _IftarDuaExpander extends StatelessWidget {
  final bool expanded;
  final bool isTr;
  final AppThemeColors colors;
  final VoidCallback onToggle;

  const _IftarDuaExpander({
    required this.expanded,
    required this.isTr,
    required this.colors,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(Icons.menu_book_outlined, size: 16, color: colors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isTr ? 'İftar Duasını Göster' : 'Show Iftar Du\'a',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.accent,
                    ),
                  ),
                ),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: colors.accent,
                ),
              ],
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              isTr
                  ? '“Allahümme leke sumtü ve bike âmentü ve aleyke tevekkeltü ve alâ rızkıke eftartü.” — Allah’ım! Senin rızan için oruç tuttum, Sana inandım, Sana güvendim ve Senin rızkınla orucumu açtım.'
                  : '“O Allah, for You I fasted, in You I believe, upon You I rely, and with Your provision I break my fast.”',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: colors.secondaryTextAlt,
              ),
            ),
          ),
      ],
    );
  }
}
