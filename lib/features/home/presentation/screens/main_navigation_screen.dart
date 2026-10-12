import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/ftue_onboarding/presentation/widgets/tutorial_overlay.dart';
import 'package:lugat/features/isometric_map/presentation/isometric_map_view.dart';
import 'package:lugat/features/knowledge_tree/presentation/screens/skill_tree_screen.dart';
import 'package:lugat/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:lugat/features/lore_book/presentation/screens/lore_book_screen.dart';
import 'package:lugat/features/pomodoro/presentation/screens/pomodoro_screen.dart';
import 'package:lugat/features/social_visit/presentation/screens/social_visit_screen.dart';
import 'package:lugat/features/swipe_cards/presentation/screens/swipe_cards_screen.dart';
import 'package:lugat/features/word_wheel/presentation/screens/word_wheel_screen.dart';
import 'package:lugat/features/daily_streak/presentation/widgets/daily_streak_modal.dart';
import 'package:lugat/features/daily_streak/providers/daily_streak_provider.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _currentIndex = 0;
  bool _showTutorial = false;

  final List<Widget> _screens = const [
    WordWheelScreen(),
    SkillTreeScreen(),
    LoreBookContainer(),
    IsometricMapView(),
  ];

  @override
  Widget build(BuildContext context) {
    final streakState = ref.watch(dailyStreakProvider);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        title: const Row(
          children: [
            Text("🏛️ Lügat",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.emeraldGreen,
                    fontSize: 18)),
          ],
        ),
        actions: [
          // 🔥 Flame Streak Badge Button
          InkWell(
            onTap: () => DailyStreakModal.show(context),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEA580C).withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF97316), width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 3),
                  Text(
                    '${streakState.currentStreak}',
                    style: const TextStyle(
                      color: Color(0xFFFDE047),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.timer_outlined, color: AppColors.warmOchre, size: 22),
            tooltip: "Pomodoro Odak",
            onPressed: () => _showPomodoroDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.people_outline, color: AppColors.cyanAccent, size: 22),
            tooltip: "Lig & Ziyaret",
            onPressed: () => _showSocialModal(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white70, size: 22),
            tooltip: "Ayarlar",
            onPressed: () => _showSettingsModal(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          if (_showTutorial)
            TutorialOverlay(
              onTutorialCompleted: () {
                setState(() {
                  _showTutorial = false;
                });
              },
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppColors.emeraldGreen,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.spellcheck),
            label: "Bulmaca",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.psychology),
            label: "Bilgi Ağacı",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: "Kitaplık",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance),
            label: "Kadim Bahçe",
          ),
        ],
      ),
    );
  }


  void _showPomodoroDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return const SizedBox(
          height: 600,
          child: PomodoroScreen(),
        );
      },
    );
  }

  void _showSocialModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return DefaultTabController(
          length: 2,
          child: SizedBox(
            height: 600,
            child: Column(
              children: [
                const TabBar(
                  indicatorColor: AppColors.emeraldGreen,
                  labelColor: AppColors.emeraldGreen,
                  tabs: [
                    Tab(
                        icon: Icon(Icons.emoji_events),
                        text: "Kütüphaneciler Ligi"),
                    Tab(icon: Icon(Icons.people), text: "Arkadaş Ziyareti"),
                  ],
                ),
                const Expanded(
                  child: TabBarView(
                    children: [
                      LeaderboardScreen(),
                      SocialVisitScreen(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }



  void _showSettingsModal(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("⚙️ Ayarlar",
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading:
                  const Icon(Icons.help_outline, color: AppColors.emeraldGreen),
              title: const Text("Rehberli Öğreticiyi Tekrar Başlat"),
              onTap: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _showTutorial = true;
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Kapat"),
          )
        ],
      ),
    );
  }
}

class LoreBookContainer extends StatelessWidget {
  const LoreBookContainer({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          toolbarHeight: 48,
          bottom: const TabBar(
            indicatorColor: AppColors.emeraldGreen,
            labelColor: AppColors.emeraldGreen,
            tabs: [
              Tab(icon: Icon(Icons.import_contacts), text: "Kadim Kitaplık"),
              Tab(icon: Icon(Icons.style), text: "Günlük Bilgi Kartları"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            LoreBookScreen(),
            SwipeCardsScreen(),
          ],
        ),
      ),
    );
  }
}
