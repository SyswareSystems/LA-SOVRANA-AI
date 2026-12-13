import 'package:flutter/material.dart';

/// Floware colours, taken from the logo (pink to purple) plus bright card colours.
class FwColors {
  static const pink = Color(0xFFEC4899);
  static const purple = Color(0xFF7C3AED);
  static const deep = Color(0xFF57307A);
  static const soft = Color(0xFFF5F0FB);
  static const green = Color(0xFF16A34A);
  static const orange = Color(0xFFF97316);
  static const teal = Color(0xFF0D9488);
  static const blue = Color(0xFF2563EB);
  static const amber = Color(0xFFF59E0B);
  static const red = Color(0xFFDC2626);
  static const ink = Color(0xFF1F1B2E);
  static const muted = Color(0xFF6B6680);

  // WhatsApp-style chat
  static const chatBar = Color(0xFF075E54);
  static const chatBg = Color(0xFFECE5DD);
  static const chatMine = Color(0xFFDCF8C6);
  static const chatSend = Color(0xFF25D366);

  static const brand = LinearGradient(
    colors: [pink, purple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient card(Color a, Color b) =>
      LinearGradient(colors: [a, b], begin: Alignment.topLeft, end: Alignment.bottomRight);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: FwColors.purple, primary: FwColors.purple, secondary: FwColors.pink);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF7F5FB),
    appBarTheme: const AppBarTheme(
      backgroundColor: FwColors.purple,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
