import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/core/providers/theme_provider.dart';
import 'package:lugat/features/daily_quests/presentation/widgets/daily_quests_dialog.dart';
import 'package:lugat/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:lugat/features/library_decor/presentation/screens/library_decor_screen.dart';
import 'package:lugat/features/pomodoro/presentation/screens/pomodoro_screen.dart';
import 'package:lugat/features/social_visit/presentation/screens/social_visit_screen.dart';
import 'package:lugat/features/daily_streak/presentation/widgets/daily_streak_modal.dart';
import 'package:lugat/features/daily_streak/providers/daily_streak_provider.dart';

class HamburgerMenuButton extends ConsumerWidget {
  final Color iconColor;
  final double iconSize;

  const HamburgerMenuButton({
    super.key,
    this.iconColor = AppColors.emeraldGreen,
    this.iconSize = 26,
  });

  void _showPomodoroDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const Dialog(
        backgroundColor: Colors.transparent,
        child: PomodoroScreen(),
      ),
    );
  }

  void _showSocialModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Expanded(child: LeaderboardScreen()),
            const Divider(),
            Expanded(child: SocialVisitScreen()),
          ],
        ),
      ),
    );
  }

  void _showDecorDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const Dialog(
        backgroundColor: Colors.transparent,
        child: LibraryDecorScreen(),
      ),
    );
  }

  void _showSettingsModal(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("⚙️ Ayarlar & Hakkında",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.palette_outlined, color: AppColors.emeraldGreen),
                title: const Text("Tema Değiştir"),
                onTap: () {
                  ref.read(themeProvider.notifier).cycleTheme();
                  Navigator.pop(ctx);
                },
              ),
              const ListTile(
                leading: Icon(Icons.info_outline, color: AppColors.warmOchre),
                title: Text("Sürüm: 1.0.0+1"),
                subtitle: Text("Lügat - Kadim Şehir & Dil Oyunu"),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return PopupMenuButton<String>(
      icon: Icon(Icons.menu, color: iconColor, size: iconSize),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      onSelected: (value) {
        switch (value) {
          case 'theme':
            ref.read(themeProvider.notifier).cycleTheme();
            break;
          case 'pomodoro':
            _showPomodoroDialog(context);
            break;
          case 'leaderboard':
            _showSocialModal(context);
            break;
          case 'decor':
            _showDecorDialog(context);
            break;
          case 'streak':
            DailyStreakModal.show(context);
            break;
          case 'quests':
            showDialog(
              context: context,
              builder: (ctx) => const DailyQuestsDialog(),
            );
            break;
          case 'settings':
            _showSettingsModal(context, ref);
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'streak',
          child: Row(
            children: [
              const Text('🔥', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 12),
              Text(
                "Günlük Seri (${ref.watch(dailyStreakProvider).currentStreak} Gün)",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'theme',
          child: Row(
            children: [
              Icon(
                themeMode == ThemeMode.system
                    ? Icons.brightness_auto
                    : (themeMode == ThemeMode.dark
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined),
                color: AppColors.warmOchre,
              ),
              const SizedBox(width: 12),
              Text(
                  "Tema: ${themeMode == ThemeMode.system ? 'Sistem' : (themeMode == ThemeMode.dark ? 'Koyu' : 'Açık')}"),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'pomodoro',
          child: Row(
            children: [
              Icon(Icons.timer_outlined, color: AppColors.emeraldGreen),
              SizedBox(width: 12),
              Text("Pomodoro Odak"),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'leaderboard',
          child: Row(
            children: [
              Icon(Icons.emoji_events_outlined, color: AppColors.warmOchre),
              SizedBox(width: 12),
              Text("Lig & Ziyaretler"),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'decor',
          child: Row(
            children: [
              Icon(Icons.deck_outlined, color: AppColors.emeraldGreen),
              SizedBox(width: 12),
              Text("Kütüphane Dekorasyonu"),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'quests',
          child: Row(
            children: [
              Icon(Icons.assignment_outlined, color: AppColors.emeraldGreen),
              SizedBox(width: 12),
              Text("Günlük Görevler"),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'settings',
          child: Row(
            children: [
              Icon(Icons.settings_outlined, color: AppColors.warmOchre),
              SizedBox(width: 12),
              Text("Ayarlar"),
            ],
          ),
        ),
      ],
    );
  }
}
