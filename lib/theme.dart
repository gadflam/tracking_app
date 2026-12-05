import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const navy = Color(0xFF0B1B5E);
  static const blue = Color(0xFF0055FF);
  static const sky = Color(0xFF1496FA);
  static const light = Color(0xFF93C5FD);
  static const bg = Color(0xFFF4F7FD);
  static const muted = Color(0xFF4A5578);
  static const border = Color(0xFFB7C4E4);
  static const chip = Color(0xFFDCE8FF);
}

ThemeData appTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.blue, primary: AppColors.blue),
  );
  OutlineInputBorder border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: 1.5),
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final btnText = GoogleFonts.montserrat(fontSize: 16, fontWeight: FontWeight.w700);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: GoogleFonts.montserratTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.navy, displayColor: AppColors.navy),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.blue),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: shape,
        textStyle: btnText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        foregroundColor: AppColors.blue,
        side: const BorderSide(color: AppColors.blue, width: 1.5),
        backgroundColor: Colors.white,
        textStyle: btnText.copyWith(fontSize: 15),
      ),
    ),
  );
}
