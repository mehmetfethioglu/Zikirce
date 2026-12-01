import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/session_avatar_widget.dart';
import '../../data/account_switcher_repository.dart';
import 'session_pin_dialog.dart';

class CreateLocalSessionDialog extends StatefulWidget {
  const CreateLocalSessionDialog({super.key});

  @override
  State<CreateLocalSessionDialog> createState() =>
      _CreateLocalSessionDialogState();
}

class _CreateLocalSessionDialogState extends State<CreateLocalSessionDialog> {
  final TextEditingController _nameController = TextEditingController();
  String _selectedAvatar = 'assets/images/avatar_male_1.png';
  String? _createdPin;

  static const List<String> _avatarPresets = [
    'assets/images/avatar_male_1.png',
    'assets/images/avatar_male_2.png',
    'assets/images/avatar_male_3.png',
    'assets/images/avatar_female_1.png',
    'assets/images/avatar_female_2.png',
    'assets/images/avatar_female_3.png',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatarFromGallery() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);
      final path = result?.files.single.path;
      if (path == null) return;
      final targetPath = await AccountSwitcherRepository.saveCustomAvatarFile(path);
      HapticService.lightImpact();
      if (mounted) {
        setState(() => _selectedAvatar = targetPath);
      }
    } catch (e) {
      debugPrint('[AccountSwitcherSheet] Avatar pick error: $e');
    }
  }

  Future<void> _pickPin() async {
    final pin = await SessionPinDialog.showCreate(
      context,
      title: 'Profil PIN Belirle',
    );
    if (pin != null && mounted) {
      setState(() => _createdPin = pin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AlertDialog(
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'Yeni Yerel Oturum Oluştur',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: colors.primaryText,
        ),
      ),
      content: _CreateLocalDialogForm(
        nameController: _nameController,
        avatarPresets: _avatarPresets,
        selectedAvatar: _selectedAvatar,
        createdPin: _createdPin,
        onPickFromGallery: _pickAvatarFromGallery,
        onSelectAvatar: (av) {
          HapticService.lightImpact();
          setState(() => _selectedAvatar = av);
        },
        onPickPin: _pickPin,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('İptal', style: TextStyle(color: colors.secondaryTextAlt)),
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
            Navigator.of(context).pop(
              (name: name, avatar: _selectedAvatar, pin: _createdPin),
            );
          },
          child: const Text('Oluştur'),
        ),
      ],
    );
  }
}

class _CreateLocalDialogForm extends StatelessWidget {
  final TextEditingController nameController;
  final List<String> avatarPresets;
  final String selectedAvatar;
  final String? createdPin;
  final VoidCallback onPickFromGallery;
  final ValueChanged<String> onSelectAvatar;
  final VoidCallback onPickPin;

  const _CreateLocalDialogForm({
    required this.nameController,
    required this.avatarPresets,
    required this.selectedAvatar,
    required this.createdPin,
    required this.onPickFromGallery,
    required this.onSelectAvatar,
    required this.onPickPin,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Profil Adı',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: nameController,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Örn: Ahmet, Ayşe, Misafir...',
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
          const SizedBox(height: 16),
          _LocalAvatarPickerRow(
            presets: avatarPresets,
            selectedAvatar: selectedAvatar,
            onPickFromGallery: onPickFromGallery,
            onSelectAvatar: onSelectAvatar,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PIN Koruması',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
              TextButton.icon(
                onPressed: onPickPin,
                icon: Icon(
                  createdPin != null
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  size: 16,
                  color:
                      createdPin != null ? colors.accent : colors.secondaryTextAlt,
                ),
                label: Text(
                  createdPin != null ? 'PIN Ayarlandı' : 'PIN Belirle',
                  style: TextStyle(
                    fontSize: 12,
                    color: createdPin != null
                        ? colors.accent
                        : colors.secondaryTextAlt,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocalAvatarPickerRow extends StatelessWidget {
  final List<String> presets;
  final String selectedAvatar;
  final VoidCallback onPickFromGallery;
  final ValueChanged<String> onSelectAvatar;

  const _LocalAvatarPickerRow({
    required this.presets,
    required this.selectedAvatar,
    required this.onPickFromGallery,
    required this.onSelectAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Avatar Seçin',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.secondaryTextAlt,
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: onPickFromGallery,
              icon: Icon(
                Icons.photo_library_rounded,
                size: 15,
                color: colors.accent,
              ),
              label: Text(
                'Galeriden',
                style: TextStyle(
                  fontSize: 12,
                  color: colors.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (!selectedAvatar.startsWith('assets/'))
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.accent, width: 2.5),
                ),
                child: ClipOval(
                  child: SessionAvatarWidget(avatarPath: selectedAvatar, size: 48),
                ),
              ),
            ...presets.map((av) {
              final isSelected = av == selectedAvatar;
              return GestureDetector(
                onTap: () => onSelectAvatar(av),
                child: Container(
                  width: 48,
                  height: 48,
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
            }),
          ],
        ),
      ],
    );
  }
}
