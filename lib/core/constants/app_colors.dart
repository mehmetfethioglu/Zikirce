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

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
