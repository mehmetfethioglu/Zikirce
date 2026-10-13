import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/hikmet_kumeleri/presentation/screens/hikmet_kumeleri_screen.dart';
import 'package:lugat/features/isometric_map/presentation/screens/ancient_settlement_screen.dart';
import 'package:lugat/features/lore_book/presentation/screens/lore_book_screen.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HikmetKumeleriScreen(),
    LoreBookScreen(),
    AncientSettlementScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkParchmentBorder : AppColors.parchmentBorder,
              width: 1.0,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          backgroundColor: isDark ? AppColors.darkParchmentSurface : AppColors.parchmentSurface,
          selectedItemColor: AppColors.varakGold,
          unselectedItemColor: isDark ? Colors.white54 : Colors.black45,
          selectedLabelStyle: GoogleFonts.cinzel(fontWeight: FontWeight.bold, fontSize: 11),
          unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontSize: 10),
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_stories_outlined),
              activeIcon: Icon(Icons.auto_stories),
              label: "Hikmet Kümeleri",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book),
              label: "Kadim Cönk",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_outlined),
              activeIcon: Icon(Icons.account_balance),
              label: "Kütüphane",
            ),
          ],
        ),
      ),
    );
  }
}
