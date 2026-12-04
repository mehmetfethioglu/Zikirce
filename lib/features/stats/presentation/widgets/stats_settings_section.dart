import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/shop_item.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../progress/state/progress_controller.dart';
import 'cloud_sync_section.dart';
import 'offline_audio_card.dart';
import 'player_avatar_widget.dart';
import 'settings_extra_sections.dart';
import 'settings_reminder_card.dart';

class StatsSettingsSection extends ConsumerWidget {
  const StatsSettingsSection({
    super.key,
    required this.progress,
    required this.onResetRequested,
    this.onDeleteAccountRequested,
  });

  final PlayerProgress progress;
  final VoidCallback onResetRequested;
  final VoidCallback? onDeleteAccountRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final controller = ref.read(progressControllerProvider.notifier);
    final themeMode = ref.watch(themeModeProvider);
    final nickname = ref.watch(playerNicknameProvider);
    final boardSpec = ShopCatalog.boardThemeById(progress.selectedBoardThemeId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Oyuncu Profili', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        _ProfileSettingsCard(
          nickname: nickname,
          progress: progress,
          onAvatarTap: () => showAvatarPickerSheet(context, ref),
          onNicknameTap: () => _editNickname(context, ref, nickname),
        ),
        const SizedBox(height: 18),
        const CloudSyncSection(),
        const SizedBox(height: 18),
        Text('Üyelik & Mağaza', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const SettingsMembershipCard(),
        const SizedBox(height: 18),
        Text('Oynanış Tercihleri', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        SettingsGameplayCard(progress: progress, controller: controller),
        const SizedBox(height: 12),
        SettingsReminderCard(progress: progress, controller: controller),
        const SizedBox(height: 18),
        Text('Ses & Dokunsal Deneyim', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        _AudioHapticsCard(progress: progress, controller: controller),
        const SizedBox(height: 12),
        OfflineAudioCard(progress: progress),
        const SizedBox(height: 18),
        Text('Görünüm & Tema', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        _AppearanceSection(
          themeMode: themeMode,
          boardTitle: boardSpec.title,
          onThemeModeChanged: (m) =>
              ref.read(themeModeProvider.notifier).setThemeMode(m),
          onOpenAtelier: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
          ),
        ),
        const SizedBox(height: 18),
        Text('Gizlilik & Destek', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const SettingsLegalSupportCard(),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: onResetRequested,
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.danger,
            side: BorderSide(color: palette.danger.withValues(alpha: 0.45)),
          ),
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('İlerlemeyi Sıfırla'),
        ),
        if (onDeleteAccountRequested != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onDeleteAccountRequested,
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.danger,
              side: BorderSide(color: palette.danger.withValues(alpha: 0.65)),
            ),
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Hesabımı ve Bulut Verilerimi Kalıcı Sil'),
          ),
        ],
      ],
    );
  }

  Future<void> _editNickname(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final nextName = await showDialog<String>(
      context: context,
      builder: (_) => _NicknameEditDialog(initial: current),
    );
    if (nextName == null || nextName.trim().length < 2 || !context.mounted) {
      return;
    }
    final claim =
        await ref.read(cloudSyncServiceProvider).claimNickname(nextName);
    if (!context.mounted) return;
    if (!claim.ok && claim.isTaken) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            claim.message ??
                'Bu kullanıcı adı başka bir oyuncu tarafından kullanılıyor.',
          ),
        ),
      );
      return;
    }
    ref.read(playerNicknameProvider.notifier).state = claim.nickname;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Oyuncu adı güncellendi: ${claim.nickname}')),
    );
  }
}

class _ProfileSettingsCard extends StatelessWidget {
  const _ProfileSettingsCard({
    required this.nickname,
    required this.progress,
    required this.onAvatarTap,
    required this.onNicknameTap,
  });

  final String nickname;
  final PlayerProgress progress;
  final VoidCallback onAvatarTap;
  final VoidCallback onNicknameTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      elevationDepth: 2,
      child: Column(
        children: [
          ListTile(
            leading: PlayerAvatarWidget(
              nickname: nickname,
              progress: progress,
              size: 38,
            ),
            title: const Text('Profil Fotoğrafı'),
            subtitle: const Text('Fotoğraf seç veya hazır ikon kullan'),
            trailing: Icon(Icons.photo_camera_outlined, color: palette.inkMuted),
            onTap: onAvatarTap,
          ),
          Divider(color: palette.border),
          ListTile(
            leading: Icon(Icons.badge_outlined, color: palette.accent),
            title: const Text('Oyuncu Adı'),
            subtitle: Text(nickname),
            trailing: Icon(Icons.edit_outlined, color: palette.inkMuted),
            onTap: onNicknameTap,
          ),
        ],
      ),
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({
    required this.themeMode,
    required this.boardTitle,
    required this.onThemeModeChanged,
    required this.onOpenAtelier,
  });

  final ThemeMode themeMode;
  final String boardTitle;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
              value: ThemeMode.system,
              label: Text('Sistem'),
              icon: Icon(Icons.brightness_auto_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              label: Text('Açık'),
              icon: Icon(Icons.light_mode_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              label: Text('Koyu'),
              icon: Icon(Icons.dark_mode_outlined),
            ),
          ],
          selected: {themeMode},
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) onThemeModeChanged(selection.first);
          },
        ),
        const SizedBox(height: 10),
        GameTactileCard(
          padding: EdgeInsets.zero,
          borderRadius: 16,
          elevationDepth: 2,
          child: ListTile(
            leading: Icon(Icons.palette_outlined, color: palette.accent),
            title: const Text('Tahta Atmosferi'),
            subtitle: Text('Aktif: $boardTitle'),
            trailing: Icon(Icons.chevron_right_rounded, color: palette.inkMuted),
            onTap: onOpenAtelier,
          ),
        ),
      ],
    );
  }
}

class _NicknameEditDialog extends StatefulWidget {
  const _NicknameEditDialog({required this.initial});

  final String initial;

  @override
  State<_NicknameEditDialog> createState() => _NicknameEditDialogState();
}

class _NicknameEditDialogState extends State<_NicknameEditDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Oyuncu Adı'),
      content: TextField(
        controller: _controller,
        maxLength: 24,
        decoration: const InputDecoration(hintText: 'Örn. MektepliOkur'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _AudioHapticsCard extends StatelessWidget {
  const _AudioHapticsCard({
    required this.progress,
    required this.controller,
  });

  final PlayerProgress progress;
  final ProgressController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      elevationDepth: 2,
      child: Column(
        children: [
          SwitchListTile.adaptive(
            title: const Text('Oyun Müziği'),
            subtitle: const Text('Oturumda dinamik gerilim ve odak müziği'),
            value: progress.musicEnabled,
            onChanged: controller.setMusicEnabled,
          ),
          Divider(color: palette.border),
          SwitchListTile.adaptive(
            title: const Text('Ses Efektleri'),
            subtitle: const Text('Harf seçimi, çözüm ve zafer efektleri'),
            value: progress.soundEnabled,
            onChanged: controller.setSoundEnabled,
          ),
          Divider(color: palette.border),
          SwitchListTile.adaptive(
            title: const Text('Sesli Anlatım (Charon)'),
            subtitle: const Text(
              'Oturumlarda anlam ipucu ve bulunan kelime seslendirmesi',
            ),
            value: progress.voiceNarrationEnabled,
            onChanged: controller.setVoiceNarrationEnabled,
          ),
          Divider(color: palette.border),
          SwitchListTile.adaptive(
            title: const Text('Dokunsal Geri Bildirim'),
            subtitle: const Text('Harf kaydırırken hafif titreşim'),
            value: progress.hapticsEnabled,
            onChanged: controller.setHapticsEnabled,
          ),
        ],
      ),
    );
  }
}
