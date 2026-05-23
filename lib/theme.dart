import 'package:flutter/material.dart';

class DmTheme {
  // Background colors
  static const Color background    = Color(0xFF0F0A05);
  static const Color panelBg       = Color(0xFF1C1209);
  static const Color cardBg        = Color(0xFF241A0A);
  static const Color inputBg       = Color(0xFF181008);

  // Borders
  static const Color divider       = Color(0xFF3D2E12);
  static const Color border        = Color(0xFF5A4020);

  // Text
  static const Color parchment     = Color(0xFFF4E4C1);
  static const Color parchmentDim  = Color(0xFF9A8060);
  static const Color parchmentFaint= Color(0xFF5A4832);

  // Accents
  static const Color gold          = Color(0xFFC9A84C);
  static const Color goldLight     = Color(0xFFE8C97A);
  static const Color goldDim       = Color(0xFF7A6030);
  static const Color bloodRed      = Color(0xFF8B1A1A);
  static const Color bloodRedLight = Color(0xFFCC3333);

  // Status
  static const Color hpGreen       = Color(0xFF2E7D32);
  static const Color hpGreenLight  = Color(0xFF4CAF50);
  static const Color deathRed      = Color(0xFFB71C1C);

  // Text styles
  static const TextStyle sectionHeader = TextStyle(
    color: gold,
    fontSize: 10,
    fontWeight: FontWeight.bold,
    letterSpacing: 1.5,
  );

  static const TextStyle label = TextStyle(
    color: parchmentDim,
    fontSize: 10,
    letterSpacing: 0.3,
  );

  static const TextStyle value = TextStyle(
    color: parchment,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  static ThemeData get theme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.dark(
      primary: gold,
      secondary: goldLight,
      surface: panelBg,
      onPrimary: background,
      onSecondary: background,
      onSurface: parchment,
    ),
    dividerColor: divider,
    dividerTheme: const DividerThemeData(color: divider, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: gold, width: 1.5),
      ),
      labelStyle: const TextStyle(color: parchmentDim, fontSize: 11),
      hintStyle: const TextStyle(color: parchmentFaint, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      isDense: true,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? gold : Colors.transparent,
      ),
      checkColor: WidgetStateProperty.all(background),
      side: const BorderSide(color: goldDim),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(goldDim),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: gold),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: goldDim,
        foregroundColor: parchment,
      ),
    ),
  );
}
