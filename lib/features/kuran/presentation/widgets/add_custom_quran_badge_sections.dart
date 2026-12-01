import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Özel Kur'an rozeti oluşturma / düzenleme üst tutamaç ve başlık satırı.
class AddCustomQuranBadgeHeader extends StatelessWidget {
  final bool isEditMode;
  final VoidCallback onClose;

  const AddCustomQuranBadgeHeader({
    super.key,
    required this.isEditMode,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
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
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text('✨', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  isEditMode
                      ? 'Rozet Hedefini Düzenle'
                      : 'Özel Kur\'an Rozeti Oluştur',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(15),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colors.cardBackgroundAlt,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(Icons.close, size: 16, color: colors.secondaryTextAlt),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Rozet adı metin girişi.
class CustomBadgeTitleField extends StatelessWidget {
  final TextEditingController controller;

  const CustomBadgeTitleField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Rozet Adı',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.borderStroke),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            controller: controller,
            style: TextStyle(fontSize: 13.5, color: colors.primaryText),
            decoration: InputDecoration(
              hintText: 'Örn: 29. Cüz Takibim / Yatsı Vakıa',
              hintStyle: TextStyle(
                fontSize: 12.5,
                color: colors.secondaryTextAlt.withValues(alpha: 0.7),
              ),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}

/// Tekrarlı açılır liste kutuları için paylaşılan etiketli seçici bileşeni.
class CustomBadgeDropdownField<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const CustomBadgeDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.borderStroke),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: colors.cardBackground,
              style: TextStyle(fontSize: 13.5, color: colors.primaryText),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

/// Emoji simgesi seçicisi ve kaydetme butonu.
class CustomBadgeEmojiAndSubmit extends StatelessWidget {
  final List<String> emojis;
  final String selectedEmoji;
  final bool isEditMode;
  final ValueChanged<String> onEmojiSelected;
  final VoidCallback onSubmit;

  const CustomBadgeEmojiAndSubmit({
    super.key,
    required this.emojis,
    required this.selectedEmoji,
    required this.isEditMode,
    required this.onEmojiSelected,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Rozet Simgesi',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: emojis.map((emoji) {
            final isSelected = emoji == selectedEmoji;
            return GestureDetector(
              onTap: () => onEmojiSelected(emoji),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFFF5252).withValues(alpha: 0.15)
                      : colors.cardBackgroundAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFFF5252)
                        : colors.borderStroke,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5252),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
            ),
            onPressed: onSubmit,
            child: Text(
              isEditMode ? 'Değişiklikleri Kaydet ✨' : 'Rozeti Oluştur ✨',
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
