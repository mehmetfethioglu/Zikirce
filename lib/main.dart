import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database/hasibu_database.dart';
import 'features/pdks/domain/pdks_models.dart';
import 'features/pdks/presentation/providers/pdks_providers.dart';
import 'features/pdks/presentation/screens/hasibu_shell_screen.dart';
import 'features/pdks/presentation/widgets/hasibu_theme_palette.dart';
import 'router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HasibuDatabase db;
  try {
    db = await HasibuDatabase.openDefault().timeout(
      const Duration(milliseconds: 3500),
    );
  } catch (_) {
    db = HasibuDatabase.inMemory();
  }

  runApp(
    ProviderScope(
      overrides: [
        hasibuDatabaseProvider.overrideWithValue(db),
      ],
      child: const HasibuApp(),
    ),
  );
}

class HasibuApp extends ConsumerWidget {
  const HasibuApp({super.key});

  ThemeMode _toFlutterThemeMode(HasibuThemeMode mode) {
    if (mode == HasibuThemeMode.system) return ThemeMode.system;
    if (mode.isDarkPreset) return ThemeMode.dark;
    return ThemeMode.light;
  }

  static ThemeData buildThemeForMode(HasibuThemeMode mode) {
    final pal = HasibuPalette.forMode(mode);
    final brightness = pal.isDark ? Brightness.dark : Brightness.light;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: pal.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: pal.bg,
      canvasColor: pal.bg,
      cardColor: pal.card,
      dividerColor: pal.border,
      extensions: <ThemeExtension<dynamic>>[pal],
      colorScheme: ColorScheme.fromSeed(
        seedColor: pal.accent,
        brightness: brightness,
      ).copyWith(
        primary: pal.activeBg,
        onPrimary: pal.activeFg,
        secondary: pal.accent,
        onSecondary: Colors.white,
        surface: pal.card,
        onSurface: pal.textPrimary,
        surfaceContainerLowest: pal.bg,
        surfaceContainerLow: pal.subtle,
        surfaceContainer: pal.subtle,
        surfaceContainerHigh: pal.chip,
        outline: pal.border,
        outlineVariant: pal.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: pal.card,
        foregroundColor: pal.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: pal.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: pal.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: buttonShape,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: buttonShape,
          foregroundColor: pal.textPrimary,
          side: BorderSide(color: pal.border),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: buttonShape,
          foregroundColor: pal.accent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: buttonShape,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: buttonShape,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll<OutlinedBorder>(buttonShape),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: pal.border),
          ),
          backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.selected)) return pal.accentSoft;
            return pal.card;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.selected)) return pal.textPrimary;
            return pal.textSecondary;
          }),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        side: BorderSide(color: pal.border),
        backgroundColor: pal.subtle,
        selectedColor: pal.accentSoft,
        checkmarkColor: pal.accent,
        labelStyle: TextStyle(
          color: pal.textPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: pal.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: pal.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: pal.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: pal.card,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: pal.border),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: pal.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: pal.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        height: 62,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: pal.card,
        indicatorColor: pal.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: pal.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: pal.subtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: pal.accent, width: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTheme = ref.watch(
      pdksDashboardProvider.select((s) => s.activeThemeMode),
    );

    final lightTheme = activeTheme.isLightPreset
        ? buildThemeForMode(activeTheme)
        : buildThemeForMode(HasibuThemeMode.light);
    final darkTheme = activeTheme.isDarkPreset
        ? buildThemeForMode(activeTheme)
        : buildThemeForMode(HasibuThemeMode.dark);

    return MaterialApp(
      title: 'Hasibu • Personel & PDKS Yönetimi',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr', 'TR'),
        Locale('en', 'US'),
      ],
      themeMode: _toFlutterThemeMode(activeTheme),
      theme: lightTheme,
      darkTheme: darkTheme,
      home: const HasibuShellScreen(),
      onGenerateRoute: HasibuRouter.generateRoute,
    );
  }
}
