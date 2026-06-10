import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Paleta de colores Premium estilo Netflix
  static const Color backgroundColor = Color(0xFF000000);
  static const Color primaryColor = Color(0xFFE50914);
  static const Color cardColor = Color(0xFF121212);
  static const Color textColor = Color(0xFFFFFFFF);
  static const Color subtitleColor = Color(0xFFB3B3B3);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundColor,
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        surface: cardColor,
        background: backgroundColor,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.bebasNeue(
          color: textColor,
          fontSize: 32,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
        titleLarge: GoogleFonts.rubik(
          color: textColor,
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: GoogleFonts.rubik(
          color: textColor,
          fontSize: 16,
        ),
        bodyMedium: GoogleFonts.rubik(
          color: subtitleColor,
          fontSize: 14,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4.0)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(4.0)),
          borderSide: BorderSide(color: primaryColor, width: 2.0),
        ),
      ),
    );
  }
}
