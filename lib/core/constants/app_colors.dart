import 'package:flutter/material.dart';

class AppColors {
  // Light Theme Palette (Açık Tema: Fildişi, Modern Zümrüt & Sıcak Kehribar)
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF1F5F9);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightBorder = Color(0xFFE2E8F0);

  // Dark Theme Palette (Gerçek Siyah / True AMOLED Black Tema)
  static const Color darkBackground = Color(0xFF000000); // Pure Black
  static const Color darkSurface = Color(0xFF121212);    // Dark Charcoal Surface
  static const Color darkCard = Color(0xFF1E1E1E);       // Dark Card Background
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFA0A0A0);
  static const Color darkBorder = Color(0xFF2C2C2C);

  // Brand Modern Accent Colors (Ortak Vurgu Renkleri)
  static const Color emeraldGreen = Color(0xFF10B981);
  static const Color warmOchre = Color(0xFFF59E0B);
  static const Color warmAmber = Color(0xFFFFB300);
  static const Color primaryGold = Color(0xFFF59E0B);
  static const Color mysticPurple = Color(0xFF8B5CF6);
  static const Color cyanAccent = Color(0xFF06B6D4);
  static const Color coralAccent = Color(0xFFF43F5E);
  static const Color deepNavy = Color(0xFF000000);
  static const Color cardDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);

  // Modern Soft Gradients (Degradeler)
  static const LinearGradient lightGradient = LinearGradient(
    colors: [Color(0xFFF8FAFC), Color(0xFFE2E8F0)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF000000), Color(0xFF121212)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF000000), Color(0xFF121212)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Traditional Parchment & Manuscript Palette (Geleneksel Parşömen & Hat Paleti)
  static const Color parchmentLight = Color(0xFFFBF7EE);   // Ham Fildişi Parşömen
  static const Color parchmentSurface = Color(0xFFF4ECE1); // Sıcak Vellum Yüzey
  static const Color parchmentCard = Color(0xFFECE2D0);    // Antika Taş/Kart
  static const Color parchmentBorder = Color(0xFFDFD3BF);  // Narin Vellum Kenarlık
  static const Color inkPrimary = Color(0xFF241C15);        // İsli Hat Mürekkebi
  static const Color inkSecondary = Color(0xFF63564A);      // Kuru Mürekkep / Açıklama
  
  // Antique Literary Accents (Kadim Edebi Aksanlar)
  static const Color varakGold = Color(0xFFC9972C);         // Varak Altın Yaldız
  static const Color varakGoldLight = Color(0xFFE9C46A);    // Parlak Altın Parıltısı
  static const Color lapisLazuli = Color(0xFF1E3A8A);       // Lapis Tezhip Mavisi
  static const Color seljukEmerald = Color(0xFF1B4332);     // Selçuklu Çini Zümrütü
  static const Color terracottaAmber = Color(0xFF9A3412);   // Yanık Toprak / Pişmiş Kil
  static const Color crimsonInk = Color(0xFF881337);        // Lal Taşı / Kırmızı Mühür

  // Dark Manuscript Palette (Gece Mütalaası - Sıcak Koyu Cilt)
  static const Color darkParchmentBg = Color(0xFF12100E);     // Deri Cilt Siyahı
  static const Color darkParchmentSurface = Color(0xFF1A1715);// Koyu Meşin Yüzey
  static const Color darkParchmentCard = Color(0xFF25211E);   // Antika Gece Kartı
  static const Color darkParchmentBorder = Color(0xFF38322B); // Koyu Kenarlık
  static const Color darkInkPrimary = Color(0xFFF5EFE6);      // Parşömen Beyazı Yazı
  static const Color darkInkSecondary = Color(0xFFA89F91);    // Küllü Yazı

  // Gold Shimmer Gradient
  static const LinearGradient goldShimmer = LinearGradient(
    colors: [Color(0xFFEAB308), Color(0xFFCA8A04), Color(0xFFFDE047)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient parchmentGradient = LinearGradient(
    colors: [Color(0xFFFBF7EE), Color(0xFFF2E8D5)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

