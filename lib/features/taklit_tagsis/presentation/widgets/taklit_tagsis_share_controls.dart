import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class TaklitTagsisShareHeader extends StatelessWidget {
  const TaklitTagsisShareHeader({super.key, required this.badgeColor, required this.onClose});

  final Color badgeColor;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(color: textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(Icons.photo_library_rounded, color: badgeColor, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Görsel İkaz Kartı Paylaş',
                  style: TextStyle(color: context.textPrimaryColor, fontSize: 17, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(icon: Icon(Icons.close_rounded, color: textSecondary), onPressed: onClose),
            ],
          ),
        ),
      ],
    );
  }
}

class TaklitTagsisShareFormatToggle extends StatelessWidget {
  const TaklitTagsisShareFormatToggle({
    super.key,
    required this.isStoryFormat,
    required this.badgeColor,
    required this.onFormatChanged,
  });

  final bool isStoryFormat;
  final Color badgeColor;
  final ValueChanged<bool> onFormatChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: context.textSecondaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Expanded(
              child: _FormatToggleOption(
                label: 'Kare / Sohbet (1:1)',
                icon: Icons.crop_square_rounded,
                isSelected: !isStoryFormat,
                badgeColor: badgeColor,
                onTap: () => onFormatChanged(false),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _FormatToggleOption(
                label: 'Hikaye (9:16)',
                icon: Icons.stay_current_portrait_rounded,
                isSelected: isStoryFormat,
                badgeColor: badgeColor,
                onTap: () => onFormatChanged(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatToggleOption extends StatelessWidget {
  const _FormatToggleOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.badgeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? context.surfaceColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)] : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isSelected ? badgeColor : textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? context.textPrimaryColor : textSecondary,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TaklitTagsisShareActions extends StatelessWidget {
  const TaklitTagsisShareActions({
    super.key,
    required this.badgeColor,
    required this.isExporting,
    required this.onSave,
    required this.onShare,
  });

  final Color badgeColor;
  final bool isExporting;
  final VoidCallback onSave;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.textPrimaryColor,
                  side: BorderSide(color: context.cardBorderColor, width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: isExporting ? null : onSave,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Görseli Kaydet', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: badgeColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: isExporting ? null : onShare,
                icon: isExporting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.share_rounded, size: 18),
                label: Text(
                  isExporting ? 'Hazırlanıyor...' : 'Görseli Paylaş (WhatsApp/Story)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
