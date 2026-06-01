import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'uygulama_renkleri.dart';

class UygulamaTemasi {
  static ThemeData get karanlikTema {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: UygulamaRenkleri.arkaPlan,
      primaryColor: UygulamaRenkleri.birincil,
      colorScheme: const ColorScheme.dark(
        primary: UygulamaRenkleri.birincil,
        secondary: UygulamaRenkleri.ikincil,
        surface: UygulamaRenkleri.yuzey,
        error: UygulamaRenkleri.hata,
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: UygulamaRenkleri.metinBirincil,
        ),
        displayMedium: GoogleFonts.outfit(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: UygulamaRenkleri.metinBirincil,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          color: UygulamaRenkleri.metinBirincil,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          color: UygulamaRenkleri.metinIkincil,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: UygulamaRenkleri.birincil,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: UygulamaRenkleri.yuzey,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: UygulamaRenkleri.birincil, width: 2),
        ),
        labelStyle: const TextStyle(color: UygulamaRenkleri.metinIkincil),
        hintStyle: const TextStyle(color: UygulamaRenkleri.metinIkincil),
      ),
    );
  }
}
