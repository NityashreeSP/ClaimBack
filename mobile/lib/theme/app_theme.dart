import 'package:flutter/material.dart';

class AppTheme {
  // Theme Colors (Forest Slate & Sage Sand)
  static const Color forestDark = Color(0xFF1B332E);       // Outer rail / primary brand
  static const Color forestSpruce = Color(0xFF25453E);     // Secondary brand / dark accents
  static const Color sageBackground = Color(0xFFF0F4F2);   // Screen background
  static const Color cardSurface = Color(0xFFF8FAF9);      // Card / Tile surface
  static const Color apricotAccent = Color(0xFFEB8A62);    // Primary button / Expired alert
  static const Color emeraldActive = Color(0xFF3D9970);    // Safe / Active badge
  static const Color textPrimary = Color(0xFF1A2623);      // Dark text
  static const Color textSecondary = Color(0xFF667370);    // Muted text
  static const Color textLight = Color(0xFFE2EBE8);        // On-dark text

  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: sageBackground,
      colorScheme: const ColorScheme.light(
        primary: forestDark,
        secondary: forestSpruce,
        surface: cardSurface,
        onSurface: textPrimary,
        error: apricotAccent,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: forestDark,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: apricotAccent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2EBE8)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD4E0DC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD4E0DC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: forestSpruce, width: 1.5),
        ),
      ),
    );
  }
}
