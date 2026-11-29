import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

class AtelierListTile extends StatelessWidget {
  const AtelierListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.owned,
    required this.equipped,
    required this.leading,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final int price;
  final bool owned;
  final bool equipped;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: equipped ? palette.accent : palette.border,
            width: equipped ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: equipped
                    ? palette.accentSoft
                    : (owned ? palette.surfaceMuted : palette.warmSoft),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                equipped ? 'Seçili' : (owned ? 'Seç' : '$price puan'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: equipped
                      ? palette.accent
                      : (owned ? palette.ink : palette.warm),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
