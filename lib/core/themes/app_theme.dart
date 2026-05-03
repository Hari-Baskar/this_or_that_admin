import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import '../../shared/styles/app_radius.dart';

class AppTheme {
  static final lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.lightBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.lightAppBarBackground,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
    ),
    cardColor: AppColors.lightCard,
    canvasColor: AppColors.lightCard,
    primaryColor: AppColors.buttonColor,
    dividerColor: AppColors.lightBorder,
    shadowColor: Colors.black12,
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.buttonColor,
    ),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(const TextTheme(
      bodySmall: TextStyle(color: AppColors.lightSecondaryText),
      bodyMedium: TextStyle(color: AppColors.lightText),
      bodyLarge: TextStyle(color: AppColors.lightText),
    )),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.lightCard,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      floatingLabelStyle: TextStyle(
        color: AppColors.buttonColor,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: AppColors.lightBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: AppColors.lightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: AppColors.buttonColor),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.lightCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.lightBorder),
      ),
      elevation: 4,
    ),
  );

  static final darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkAppBarBackground,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: true,
    ),
    cardColor: AppColors.darkCard,
    canvasColor: AppColors.darkCard,
    primaryColor: AppColors.buttonColor,
    dividerColor: AppColors.darkBorder,
    shadowColor: Colors.black.withOpacity(0.4),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.buttonColor,
    ),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(const TextTheme(
      bodySmall: TextStyle(color: AppColors.darkSecondaryText),
      bodyMedium: TextStyle(color: AppColors.darkText),
      bodyLarge: TextStyle(color: AppColors.darkText),
    )),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.darkCard.withOpacity(0.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      floatingLabelStyle: const TextStyle(
        color: AppColors.buttonColor,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)), // Based on AppRadius.r12 = 6.r
        borderSide: const BorderSide(color: AppColors.darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: const BorderSide(color: AppColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: const BorderSide(color: AppColors.buttonColor, width: 1.5),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.darkCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: AppColors.darkBorder),
      ),
      elevation: 8,
    ),
  );
}
