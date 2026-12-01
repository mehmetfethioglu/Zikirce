import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

String getSoundDisplayName(String soundKey, AppLocalizations l10n) {
  final lower = soundKey.toLowerCase();
  if (lower.contains('ezan')) {
    return l10n.isTurkish ? 'Ezan Sesi' : 'Adhan Sound';
  } else if (lower.contains('sela') || lower.contains('salâ') || lower.contains('sala')) {
    return l10n.isTurkish ? 'Salâ Sesi' : 'Sala Sound';
  } else if (lower.contains('feraciye')) {
    return l10n.isTurkish ? 'Feraciye Duası' : 'Feraciye Prayer';
  } else if (soundKey.contains('Bülbül') || soundKey.contains('Nightingale') || lower.contains('bulbul')) {
    return l10n.settingsSoundNightingale;
  } else if (soundKey.contains('Kumru') || soundKey.contains('Dove') || lower.contains('kumru')) {
    return l10n.settingsSoundDove;
  } else if (soundKey.contains('Sessiz') || soundKey.contains('Silent')) {
    return l10n.isTurkish ? 'Sessiz' : 'Silent';
  } else {
    return l10n.settingsSoundDefaultClick;
  }
}

String soundDisplayToRaw(String display) {
  final lower = display.toLowerCase();
  if (lower.contains('ezan') || lower.contains('adhan')) {
    return 'Ezan Sesi';
  } else if (lower.contains('sela') || lower.contains('salâ') || lower.contains('sala')) {
    return 'Salâ Sesi';
  } else if (lower.contains('feraciye')) {
    return 'Feraciye Duası';
  } else if (display.contains('Bülbül') || display.contains('Nightingale')) {
    return 'Bülbül Sesi';
  } else if (display.contains('Kumru') || display.contains('Dove')) {
    return 'Kumru Sesi';
  } else if (display.contains('Sessiz') || display.contains('Silent')) {
    return 'Sessiz';
  } else {
    return 'Varsayılan (Tıklama Sesi)';
  }
}

class SettingsCategoryHeader extends StatelessWidget {
  final String title;
  final Color textColor;

  const SettingsCategoryHeader({
    super.key,
    required this.title,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }
}

class SettingsContainerCard extends StatelessWidget {
  final AppThemeColors colors;
  final Widget child;

  const SettingsContainerCard({
    super.key,
    required this.colors,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class SettingsSelectionCard extends StatelessWidget {
  final String title;
  final String flag;
  final bool isSelected;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const SettingsSelectionCard({
    super.key,
    required this.title,
    required this.flag,
    required this.isSelected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? colors.cardBackground : colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? colors.accent : colors.borderStroke,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: colors.accent.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Text(flag, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: colors.primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.check_circle_rounded, size: 14, color: colors.accent),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsThemeOptionCard extends StatelessWidget {
  final String title;
  final String icon;
  final bool isSelected;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const SettingsThemeOptionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? colors.cardBackground : colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? colors.accent : colors.borderStroke,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: colors.primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 2),
                    Icon(Icons.check, size: 11, color: colors.accent),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsDropdownRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final List<String> items;
  final AppThemeColors colors;
  final ValueChanged<String?> onChanged;

  const SettingsDropdownRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.colors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 10, color: colors.secondaryTextAlt)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: BoxDecoration(
            color: colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.borderStroke),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : items.first,
              icon: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: colors.primaryText),
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: colors.primaryText),
              dropdownColor: colors.cardBackground,
              items: items.map((it) {
                return DropdownMenuItem<String>(
                  value: it,
                  child: Text(it),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsGoalRow extends StatelessWidget {
  final String title;
  final int count;
  final bool isEnabled;
  final ValueChanged<bool> onToggle;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final AppThemeColors colors;
  final ValueChanged<int>? onValueChanged;
  final int min;
  final int max;
  final bool hideSwitch;

  const SettingsGoalRow({
    super.key,
    required this.title,
    required this.count,
    required this.isEnabled,
    required this.onToggle,
    required this.onMinus,
    required this.onPlus,
    required this.colors,
    this.onValueChanged,
    this.min = 1,
    this.max = 100000,
    this.hideSwitch = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.primaryText),
          ),
        ),
        _EditableGoalCounter(
          count: count,
          min: min,
          max: max,
          onMinus: onMinus,
          onPlus: onPlus,
          onValueChanged: onValueChanged,
          colors: colors,
        ),
        if (!hideSwitch) ...[
          const SizedBox(width: 8),
          Switch(
            value: isEnabled,
            activeTrackColor: colors.accent,
            onChanged: onToggle,
          ),
        ],
      ],
    );
  }
}

class _EditableGoalCounter extends StatefulWidget {
  final int count;
  final int min;
  final int max;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<int>? onValueChanged;
  final AppThemeColors colors;

  const _EditableGoalCounter({
    required this.count,
    required this.min,
    required this.max,
    required this.onMinus,
    required this.onPlus,
    required this.colors,
    this.onValueChanged,
  });

  @override
  State<_EditableGoalCounter> createState() => _EditableGoalCounterState();
}

class _EditableGoalCounterState extends State<_EditableGoalCounter> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.count}');
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _commitValue();
    } else {
      _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
    }
  }

  @override
  void didUpdateWidget(covariant _EditableGoalCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count && !_focusNode.hasFocus) {
      _controller.text = '${widget.count}';
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _commitValue() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed != null && parsed >= widget.min && parsed <= widget.max) {
      if (parsed != widget.count) {
        widget.onValueChanged?.call(parsed);
      }
    } else {
      _controller.text = '${widget.count}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: widget.colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.colors.borderStroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () {
              if (_focusNode.hasFocus) _focusNode.unfocus();
              widget.onMinus();
            },
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Icon(Icons.remove, size: 16, color: widget.colors.primaryText),
            ),
          ),
          SizedBox(
            width: 48,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: widget.colors.primaryText),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                border: InputBorder.none,
              ),
              onSubmitted: (_) {
                _commitValue();
                _focusNode.unfocus();
              },
            ),
          ),
          InkWell(
            onTap: () {
              if (_focusNode.hasFocus) _focusNode.unfocus();
              widget.onPlus();
            },
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Icon(Icons.add, size: 16, color: widget.colors.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}
