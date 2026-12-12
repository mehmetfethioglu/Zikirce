import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/family_profile_engine.dart';
import 'family_profile_editor_parts.dart';

/// Unified modal sheet for creating or editing a family health profile.
class FamilyProfileEditorSheet extends StatefulWidget {
  final FamilyProfile? existingProfile;
  final Future<void> Function(String name, List<String> restrictions) onSave;
  final Future<void> Function()? onActivate;
  final VoidCallback? onOpenSensitivity;

  const FamilyProfileEditorSheet({
    super.key,
    this.existingProfile,
    required this.onSave,
    this.onActivate,
    this.onOpenSensitivity,
  });

  static Future<void> showCreate(
    BuildContext context, {
    required Future<void> Function(String name, List<String> restrictions) onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FamilyProfileEditorSheet(onSave: onSave),
    );
  }

  static Future<void> showEdit(
    BuildContext context, {
    required FamilyProfile profile,
    required Future<void> Function(String name, List<String> restrictions) onSave,
    Future<void> Function()? onActivate,
    VoidCallback? onOpenSensitivity,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FamilyProfileEditorSheet(
        existingProfile: profile,
        onSave: onSave,
        onActivate: onActivate,
        onOpenSensitivity: onOpenSensitivity,
      ),
    );
  }

  @override
  State<FamilyProfileEditorSheet> createState() => _FamilyProfileEditorSheetState();
}

class _FamilyProfileEditorSheetState extends State<FamilyProfileEditorSheet> {
  late final TextEditingController _nameController;
  late final Set<String> _selectedRestrictions;
  bool _saving = false;

  bool get _isEditing => widget.existingProfile != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingProfile;
    _nameController = TextEditingController(text: existing?.profileName ?? '');
    _selectedRestrictions = existing != null
        ? Set<String>.from(existing.restrictions)
        : {'SYNTHETIC_COLORS', 'HIGH_SUGAR'};
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toggleRestriction(String key, bool selected) {
    setState(() {
      if (selected) {
        _selectedRestrictions.add(key);
      } else {
        _selectedRestrictions.remove(key);
      }
    });
  }

  Future<void> _handleSave() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    await widget.onSave(name, _selectedRestrictions.toList());
    if (!mounted) return;
    Navigator.of(context).pop();
    if (_isEditing) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name profili başarıyla güncellendi.'),
          backgroundColor: AppColors.primaryEmerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    final textSecondary = context.textSecondaryColor;
    final borderColor = context.borderColor;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, -4)),
        ],
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(color: textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)),
          ),
          EditorSheetHeader(
            isEditing: _isEditing,
            subtitle: _isEditing
                ? widget.existingProfile!.profileName
                : 'Aileniz için özel sağlık ve hassasiyet profili oluşturun',
            onClose: () => Navigator.of(context).pop(),
          ),
          Divider(height: 1, color: borderColor),
          Expanded(
            child: EditorBodyForm(
              nameController: _nameController,
              isEditing: _isEditing,
              existingProfile: widget.existingProfile,
              selectedRestrictions: _selectedRestrictions,
              onToggleRestriction: _toggleRestriction,
              onActivate: widget.onActivate,
              onOpenSensitivity: widget.onOpenSensitivity,
            ),
          ),
          EditorFooterButton(
            surfaceColor: surfaceColor,
            borderColor: borderColor,
            isEditing: _isEditing,
            saving: _saving,
            onSave: _handleSave,
          ),
        ],
      ),
    );
  }
}
