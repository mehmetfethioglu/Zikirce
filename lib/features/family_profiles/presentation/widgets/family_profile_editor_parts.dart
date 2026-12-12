import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/family_profile_engine.dart';

/// Header row for creating or editing a family profile bottom sheet.
class EditorSheetHeader extends StatelessWidget {
  final bool isEditing;
  final String subtitle;
  final VoidCallback onClose;

  const EditorSheetHeader({
    super.key,
    required this.isEditing,
    required this.subtitle,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.primaryEmerald.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(
              isEditing ? Icons.edit_note_rounded : Icons.person_add_alt_1_rounded,
              color: AppColors.primaryEmerald,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing ? 'Profili Düzenle' : 'Yeni Aile Profili Ekle',
                  style: TextStyle(color: context.textPrimaryColor, fontSize: 17, fontWeight: FontWeight.bold),
                ),
                Text(subtitle, style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5)),
              ],
            ),
          ),
          IconButton(onPressed: onClose, icon: Icon(Icons.close_rounded, color: context.textSecondaryColor)),
        ],
      ),
    );
  }
}

/// Scrollable body form for [FamilyProfileEditorSheet].
class EditorBodyForm extends StatelessWidget {
  final TextEditingController nameController;
  final bool isEditing;
  final FamilyProfile? existingProfile;
  final Set<String> selectedRestrictions;
  final void Function(String key, bool selected) onToggleRestriction;
  final Future<void> Function()? onActivate;
  final VoidCallback? onOpenSensitivity;

  const EditorBodyForm({
    super.key,
    required this.nameController,
    required this.isEditing,
    required this.existingProfile,
    required this.selectedRestrictions,
    required this.onToggleRestriction,
    required this.onActivate,
    required this.onOpenSensitivity,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;
    final borderColor = context.borderColor;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Profil Adı', style: TextStyle(color: textPrimary, fontSize: 13, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: nameController,
          style: TextStyle(color: textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Ör: Küçük Ali, Eşim, Annem',
            hintStyle: TextStyle(color: textSecondary),
            prefixIcon: Icon(isEditing ? Icons.badge_outlined : Icons.person_outline_rounded, color: AppColors.primaryEmerald),
            filled: true,
            fillColor: borderColor.withValues(alpha: 0.15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primaryEmerald, width: 1.8)),
          ),
        ),
        if (isEditing && !existingProfile!.isActive && onActivate != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              await onActivate!();
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: const Text('Bu Profili Aktif Profil Yap'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryEmerald,
              side: const BorderSide(color: AppColors.primaryEmerald),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ],
        const SizedBox(height: 18),
        _RestrictionsSectionHeader(selectedCount: selectedRestrictions.length, isEditing: isEditing),
        const SizedBox(height: 12),
        ...FamilyProfileEngine.restrictionMeta.entries.map((entry) {
          return _RestrictionCheckTile(
            restrictionKey: entry.key,
            label: entry.value.label,
            description: entry.value.description,
            isSelected: selectedRestrictions.contains(entry.key),
            onToggle: (val) => onToggleRestriction(entry.key, val),
          );
        }),
        if (isEditing && onOpenSensitivity != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              onOpenSensitivity!();
            },
            icon: const Icon(Icons.tune_rounded, size: 16, color: AppColors.primaryEmerald),
            label: const Text(
              'Puanlama Hassasiyetleri (Şeker, Tuz, Katkı) ➔',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryEmerald),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.primaryEmerald.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ],
    );
  }
}

/// Primary sticky footer save button for [FamilyProfileEditorSheet].
class EditorFooterButton extends StatelessWidget {
  final Color surfaceColor;
  final Color borderColor;
  final bool isEditing;
  final bool saving;
  final VoidCallback onSave;

  const EditorFooterButton({
    super.key,
    required this.surfaceColor,
    required this.borderColor,
    required this.isEditing,
    required this.saving,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: surfaceColor, border: Border(top: BorderSide(color: borderColor))),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryEmerald,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
          label: Text(
            isEditing ? 'Değişiklikleri Kaydet' : 'Profili Kaydet',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          onPressed: saving ? null : onSave,
        ),
      ),
    );
  }
}

class _RestrictionsSectionHeader extends StatelessWidget {
  final int selectedCount;
  final bool isEditing;

  const _RestrictionsSectionHeader({required this.selectedCount, required this.isEditing});

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    final borderColor = context.borderColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                isEditing ? 'Alerji & Diyet Kısıtlamaları' : 'Alerji & Diyet Kısıtlamaları (Kırmızı Çizgiler)',
                style: TextStyle(color: context.textPrimaryColor, fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: selectedCount > 0 ? AppColors.primaryEmerald.withValues(alpha: 0.15) : borderColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$selectedCount Seçili',
                style: TextStyle(
                  color: selectedCount > 0 ? AppColors.primaryEmerald : textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isEditing
              ? 'Bu profile özel kırmızı çizgileri seçin. Üründe tespit edildiğinde anında uyarı verilir.'
              : 'Bu profile özel kısıtlamaları seçin. Taramalarda bu içerikler anında tespit edilir.',
          style: TextStyle(color: textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _RestrictionCheckTile extends StatelessWidget {
  final String restrictionKey;
  final String label;
  final String description;
  final bool isSelected;
  final ValueChanged<bool> onToggle;

  const _RestrictionCheckTile({
    required this.restrictionKey,
    required this.label,
    required this.description,
    required this.isSelected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = context.borderColor;
    final textSecondary = context.textSecondaryColor;
    final icon = FamilyProfileEngine.getRestrictionIcon(restrictionKey);

    return GestureDetector(
      onTap: () => onToggle(!isSelected),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryEmerald.withValues(alpha: 0.08) : context.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primaryEmerald : borderColor,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryEmerald.withValues(alpha: 0.16) : borderColor.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: isSelected ? AppColors.primaryEmerald : textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(description, style: TextStyle(color: textSecondary, fontSize: 11, height: 1.25)),
                ],
              ),
            ),
            Switch.adaptive(value: isSelected, activeThumbColor: AppColors.primaryEmerald, onChanged: onToggle),
          ],
        ),
      ),
    );
  }
}
