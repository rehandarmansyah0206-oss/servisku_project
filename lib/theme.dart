import 'package:flutter/material.dart';

class C {
  static const navy = Color(0xFF0B2545);
  static const navy2 = Color(0xFF13315C);
  static const orange = Color(0xFFFF7A1A);
  static const bg = Color(0xFFF4F6FA);
  static const text = Color(0xFF1B2B45);
  static const muted = Color(0xFF6B7A90);
  static const line = Color(0xFFE3E8F0);
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.navy).copyWith(
    primary: C.navy,
    onPrimary: Colors.white,
    secondary: C.orange,
    surface: Colors.white,
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: C.navy,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(C.line),
      enabledBorder: border(C.line),
      focusedBorder: border(C.orange, 1.6),
      errorBorder: border(Colors.red),
      focusedErrorBorder: border(Colors.red, 1.6),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: C.orange,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(88, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.navy,
        minimumSize: const Size(88, 52),
        side: const BorderSide(color: C.navy),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: C.orange,
      foregroundColor: Colors.white,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0x26FF7A1A),
      height: 66,
    ),
  );
}
