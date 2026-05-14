// lib/theme.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand palette
  static const Color primary = Color(0xFF1A237E);    // deep indigo
  static const Color secondary = Color(0xFF00BCD4);  // cyan accent
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF57F17);
  static const Color error = Color(0xFFC62828);
  static const Color surface = Color(0xFFF5F7FA);
  static const Color cardBg = Colors.white;

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          secondary: secondary,
          surface: surface,
        ),
        scaffoldBackgroundColor: surface,
        textTheme: GoogleFonts.plusJakartaSansTextTheme().copyWith(
          displayLarge: GoogleFonts.spaceMono(
              fontSize: 32, fontWeight: FontWeight.w700, color: primary),
          headlineMedium: GoogleFonts.plusJakartaSans(
              fontSize: 22, fontWeight: FontWeight.w700, color: primary),
          titleLarge: GoogleFonts.plusJakartaSans(
              fontSize: 17, fontWeight: FontWeight.w600),
          bodyMedium: GoogleFonts.plusJakartaSans(fontSize: 14),
          labelSmall: GoogleFonts.spaceMono(fontSize: 10, letterSpacing: 1.2),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: GoogleFonts.plusJakartaSans(
              fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        cardTheme: CardThemeData(
          color: cardBg,
          elevation: 2,
          shadowColor: primary.withOpacity(0.08),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: primary.withOpacity(0.08),
          selectedColor: primary,
          labelStyle: GoogleFonts.plusJakartaSans(fontSize: 12),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        ),
        navigationRailTheme: NavigationRailThemeData(
          backgroundColor: primary,
          selectedIconTheme:
              const IconThemeData(color: Colors.white, size: 22),
          unselectedIconTheme:
              IconThemeData(color: Colors.white.withOpacity(0.5), size: 22),
          selectedLabelTextStyle: GoogleFonts.plusJakartaSans(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
          unselectedLabelTextStyle: GoogleFonts.plusJakartaSans(
              color: Colors.white.withOpacity(0.5), fontSize: 12),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: secondary,
          foregroundColor: Colors.white,
          elevation: 4,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
        ),
      );
}
