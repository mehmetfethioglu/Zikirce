import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/profile_avatar_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../progress/state/progress_controller.dart';

@immutable
class AvatarPresetSpec {
  const AvatarPresetSpec({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final IconData icon;
  final Color color;
}

const List<AvatarPresetSpec> kAvatarPresets = [
  AvatarPresetSpec(
    id: 'preset_quill',
    title: 'Altın Kalem',
    icon: Icons.edit_note_rounded,
    color: Color(0xFFE59A1A),
  ),
  AvatarPresetSpec(
    id: 'preset_crescent',
    title: 'Zümrüt Hilal',
    icon: Icons.nightlight_round,
    color: Color(0xFF53968C),
  ),
  AvatarPresetSpec(
    id: 'preset_book',
    title: 'Hikmet Kitabı',
    icon: Icons.auto_stories_rounded,
    color: Color(0xFF5C7BB5),
  ),
  AvatarPresetSpec(
    id: 'preset_compass',
    title: 'Pusula',
    icon: Icons.explore_rounded,
    color: Color(0xFFEB5E37),
  ),
  AvatarPresetSpec(
    id: 'preset_star',
    title: 'Altın Yıldız',
    icon: Icons.star_rounded,
    color: Color(0xFFD5B184),
  ),
  AvatarPresetSpec(
    id: 'preset_lamp',
    title: 'Kandil',
    icon: Icons.lightbulb_rounded,
    color: Color(0xFF8C5A3C),
  ),
];

AvatarPresetSpec? _findPreset(String? id) {
  if (id == null) return null;
  for (final p in kAvatarPresets) {
    if (p.id == id) return p;
  }
  return null;
}

class PlayerAvatarWidget extends StatelessWidget {
  const PlayerAvatarWidget({
    super.key,
    required this.nickname,
    required this.progress,
    this.size = 56,
    this.editable = false,
    this.isPlusActive = false,
    this.onTap,
  });

  final String nickname;
  final PlayerProgress progress;
  final double size;
  final bool editable;
  final bool isPlusActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final path = progress.avatarPath;
    final hasFile = path != null && path.isNotEmpty && File(path).existsSync();
    final preset = _findPreset(progress.avatarPresetId);
    final ringColor = isPlusActive ? palette.arenaGold : palette.inkOutline;

    final avatarBody = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: preset?.color.withValues(alpha: 0.16) ?? palette.accentSoft,
        border: Border.all(color: ringColor, width: isPlusActive ? 2.4 : 1.7),
        image: hasFile
            ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: hasFile
          ? null
          : (preset != null
              ? Icon(preset.icon, color: preset.color, size: size * 0.5)
              : Text(
                  _initials(nickname),
                  style: TextStyle(
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w900,
                    color: palette.accent,
                  ),
                )),
    );

    final widgetWithBadge = Stack(
      clipBehavior: Clip.none,
      children: [
        avatarBody,
        if (editable)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.arenaGold,
                border: Border.all(color: palette.inkOutline, width: 1.4),
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                size: 12,
                color: palette.inkOutline,
              ),
            ),
          ),
      ],
    );

    if (onTap == null) return widgetWithBadge;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Semantics(
        button: true,
        container: true,
        excludeSemantics: true,
        label: 'Profil fotoğrafını değiştir',
        child: widgetWithBadge,
      ),
    );
  }

  String _initials(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'C';
    final parts = clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }
}

Future<void> showAvatarPickerSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _AvatarPickerSheet(parentRef: ref),
  );
}

class _AvatarPickerSheet extends StatelessWidget {
  const _AvatarPickerSheet({required this.parentRef});

  final WidgetRef parentRef;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final progress = parentRef.read(progressControllerProvider).progress;
    final avatarSvc = parentRef.read(profileAvatarServiceProvider);
    final progressCtrl = parentRef.read(progressControllerProvider.notifier);

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        16,
        18,
        18 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: palette.inkOutline, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Profil Görseli Seç',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: palette.ink,
            ),
          ),
          const SizedBox(height: 12),
          _AvatarSourceButtons(avatarSvc: avatarSvc, progressCtrl: progressCtrl),
          const SizedBox(height: 14),
          Text(
            'Veya Hazır Oyun İkonu Seç:',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: palette.inkMuted,
            ),
          ),
          const SizedBox(height: 10),
          _PresetAvatarRow(progress: progress, progressCtrl: progressCtrl),
          if (progress.avatarPath != null || progress.avatarPresetId != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  await avatarSvc.clearSavedAvatar(progress.avatarPath);
                  await progressCtrl.setAvatar(clearPhoto: true);
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Text('Görseli Kaldır', style: TextStyle(color: palette.danger)),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvatarSourceButtons extends StatelessWidget {
  const _AvatarSourceButtons({
    required this.avatarSvc,
    required this.progressCtrl,
  });

  final ProfileAvatarService avatarSvc;
  final ProgressController progressCtrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final picked = await avatarSvc.pickFromGallery();
              if (picked != null) await progressCtrl.setAvatar(filePath: picked);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.photo_library_rounded, size: 18),
            label: const Text('Galeriden Seç'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final picked = await avatarSvc.pickFromCamera();
              if (picked != null) await progressCtrl.setAvatar(filePath: picked);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.photo_camera_rounded, size: 18),
            label: const Text('Kamera'),
          ),
        ),
      ],
    );
  }
}

class _PresetAvatarRow extends StatelessWidget {
  const _PresetAvatarRow({
    required this.progress,
    required this.progressCtrl,
  });

  final PlayerProgress progress;
  final ProgressController progressCtrl;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kAvatarPresets.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, idx) {
          final preset = kAvatarPresets[idx];
          final selected = progress.avatarPresetId == preset.id &&
              (progress.avatarPath == null || progress.avatarPath!.isEmpty);
          return GestureDetector(
            onTap: () async {
              await progressCtrl.setAvatar(presetId: preset.id);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: Column(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: preset.color.withValues(alpha: 0.16),
                    border: Border.all(
                      color: selected ? palette.inkOutline : preset.color,
                      width: selected ? 2.2 : 1.3,
                    ),
                  ),
                  child: Icon(preset.icon, color: preset.color, size: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  preset.title,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
