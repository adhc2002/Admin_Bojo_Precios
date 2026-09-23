import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BojoAdminColors {
  static const ink = Color(0xFF102016);
  static const inkSoft = Color(0xFF47564D);
  static const green = Color(0xFF2F8F57);
  static const greenDark = Color(0xFF206B3E);
  static const mint = Color(0xFFEAF6EE);
  static const amber = Color(0xFFD48A24);
  static const amberSoft = Color(0xFFFFF5E5);
  static const blue = Color(0xFF3978B8);
  static const blueSoft = Color(0xFFEAF2FB);
  static const red = Color(0xFFD5534C);
  static const redSoft = Color(0xFFFDEDEC);
  static const paper = Color(0xFFF7F9F7);
  static const surface = Colors.white;
  static const line = Color(0xFFE2E9E4);
  static const muted = Color(0xFF718078);
}

class BojoAdminTheme {
  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final text = GoogleFonts.dmSansTextTheme(base.textTheme);

    return base.copyWith(
      scaffoldBackgroundColor: BojoAdminColors.paper,
      colorScheme: const ColorScheme.light(
        primary: BojoAdminColors.green,
        onPrimary: Colors.white,
        secondary: BojoAdminColors.amber,
        onSecondary: Colors.white,
        surface: BojoAdminColors.surface,
        onSurface: BojoAdminColors.ink,
        error: BojoAdminColors.red,
      ),
      textTheme: text.copyWith(
        headlineLarge: GoogleFonts.fraunces(
          fontWeight: FontWeight.w700,
          color: BojoAdminColors.ink,
        ),
        headlineMedium: GoogleFonts.fraunces(
          fontWeight: FontWeight.w700,
          color: BojoAdminColors.ink,
        ),
        titleLarge: GoogleFonts.dmSans(
          fontWeight: FontWeight.w700,
          color: BojoAdminColors.ink,
        ),
        titleMedium: GoogleFonts.dmSans(
          fontWeight: FontWeight.w700,
          color: BojoAdminColors.ink,
        ),
        bodyLarge: GoogleFonts.dmSans(color: BojoAdminColors.inkSoft),
        bodyMedium: GoogleFonts.dmSans(color: BojoAdminColors.inkSoft),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: BojoAdminColors.surface,
        foregroundColor: BojoAdminColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: BojoAdminColors.ink,
        ),
        iconTheme: const IconThemeData(color: BojoAdminColors.ink),
      ),
      cardTheme: CardThemeData(
        color: BojoAdminColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: BojoAdminColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.dmSans(color: BojoAdminColors.muted),
        labelStyle: GoogleFonts.dmSans(color: BojoAdminColors.inkSoft),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BojoAdminColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BojoAdminColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BojoAdminColors.green, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: BojoAdminColors.green,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BojoAdminColors.ink,
          minimumSize: const Size(0, 46),
          side: const BorderSide(color: BojoAdminColors.line),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: BojoAdminColors.greenDark,
          textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: BojoAdminColors.mint,
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: BojoAdminColors.greenDark,
        unselectedLabelColor: BojoAdminColors.muted,
        indicatorColor: BojoAdminColors.green,
        dividerColor: BojoAdminColors.line,
        labelStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w800),
        unselectedLabelStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BojoAdminColors.ink,
        contentTextStyle: GoogleFonts.dmSans(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: BojoAdminColors.ink,
        ),
      ),
      dividerTheme: const DividerThemeData(color: BojoAdminColors.line, thickness: 1),
    );
  }
}
