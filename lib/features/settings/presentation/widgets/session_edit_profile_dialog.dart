import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/session_avatar_widget.dart';
import '../../data/session_account_repository.dart';

class SessionEditProfileDialog extends StatefulWidget {
  final UserSession session;
  final List<String> avatarPresets;

  const SessionEditProfileDialog({
    super.key,
    required this.session,
    required this.avatarPresets,
  });

  @override
  State<SessionEditProfileDialog> createState() =>
      _SessionEditProfileDialogState();
}

class _SessionEditProfileDialogState extends State<SessionEditProfileDialog> {
  late final TextEditingController _nameController;
  late String _selectedAvatar;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.session.displayName);
    _selectedAvatar = widget.session.avatar;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatarFromGallery() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);
      final path = result?.files.single.path;
      if (path != null) {
        final targetPath = await SessionAccountRepository.savePickedAvatarFile(
          sourcePath: path,
          sessionId: widget.session.id,
        );
        HapticService.lightImpact();
        if (mounted) {
          setState(() => _selectedAvatar = targetPath);
        }
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Fotoğraf seçme hatası: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AlertDialog(
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Icon(Icons.edit_note_rounded, color: colors.accent, size: 24),
          const SizedBox(width: 8),
          Text(
            context.l10n.translate('Session_EditProfile'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
      content: _EditProfileDialogBody(
        avatarPresets: widget.avatarPresets,
        selectedAvatar: _selectedAvatar,
        nameController: _nameController,
        onPickFromGallery: _pickAvatarFromGallery,
        onSelectPreset: (av) {
          HapticService.lightImpact();
          setState(() => _selectedAvatar = av);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            context.l10n.translate('Session_CancelBtn'),
            style: TextStyle(color: colors.secondaryTextAlt),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () {
            final name = _nameController.text.trim();
            if (name.isEmpty) return;
            Navigator.of(context).pop((name: name, avatar: _selectedAvatar));
          },
          child: Text(context.l10n.translate('Session_SaveBtn')),
        ),
      ],
    );
  }
}

class _EditProfileDialogBody extends StatelessWidget {
  final List<String> avatarPresets;
  final String selectedAvatar;
  final TextEditingController nameController;
  final VoidCallback onPickFromGallery;
  final ValueChanged<String> onSelectPreset;

  const _EditProfileDialogBody({
    required this.avatarPresets,
    required this.selectedAvatar,
    required this.nameController,
    required this.onPickFromGallery,
    required this.onSelectPreset,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _EditAvatarPreview(avatarPath: selectedAvatar),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.accent,
                side: BorderSide(color: colors.accent, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.photo_library_rounded, size: 18),
              label: const Text(
                'Galeriden Fotoğraf Seç',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: onPickFromGallery,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Veya Hazır Avatar Seçin',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 8),
          _AvatarPresetsWrap(
            presets: avatarPresets,
            selectedAvatar: selectedAvatar,
            onSelect: onSelectPreset,
          ),
          const SizedBox(height: 18),
          Text(
            'Görünen Profil Adı',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: nameController,
            decoration: InputDecoration(
              hintText: 'Profil Adı',
              filled: true,
              fillColor: colors.primaryText.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.borderStroke),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditAvatarPreview extends StatelessWidget {
  final String avatarPath;

  const _EditAvatarPreview({required this.avatarPath});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.accent, width: 3),
              boxShadow: [
                BoxShadow(
                  color: colors.accent.withValues(alpha: 0.25),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipOval(
              child: SessionAvatarWidget(avatarPath: avatarPath, size: 80),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.photo_camera_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarPresetsWrap extends StatelessWidget {
  final List<String> presets;
  final String selectedAvatar;
  final ValueChanged<String> onSelect;

  const _AvatarPresetsWrap({
    required this.presets,
    required this.selectedAvatar,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: presets.map((av) {
        final isSelected = av == selectedAvatar;
        return GestureDetector(
          onTap: () => onSelect(av),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? colors.accent : colors.borderStroke,
                width: isSelected ? 2.5 : 1,
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                av,
                fit: BoxFit.cover,
                cacheWidth: 120,
                cacheHeight: 120,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
