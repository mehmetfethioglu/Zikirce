import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_theme.dart';
import 'package:lugat/core/providers/theme_provider.dart';
import 'package:lugat/core/services/supabase_service.dart';
import 'package:lugat/features/home/presentation/screens/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🟢 Supabase Bağlantısı
  await SupabaseService.instance.initialize(
    url: 'https://zcgjmweeohbzwvkfdxhd.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InpjZ2ptd2Vlb2hiend2a2ZkeGhkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODQ0NjEzNTIsImV4cCI6MjEwMDAzNzM1Mn0.00QMefWRf9gIou6QVqGr5cB_oLbUH8F4ss6qlcSQvfg',
  );

  runApp(
    const ProviderScope(
      child: LugatApp(),
    ),
  );
}

class LugatApp extends ConsumerWidget {
  const LugatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'Lügat: Kadim Kütüphane',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const MainNavigationScreen(),
    );
  }
}
