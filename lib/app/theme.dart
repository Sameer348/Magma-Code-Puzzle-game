import 'package:flutter/material.dart';

abstract final class MagmaColors {
  static const night = Color(0xFF0E0605);
  static const basalt = Color(0xFF1C1110);
  static const rockLight = Color(0xFF3A2620);
  static const magma = Color(0xFFFF6A1A);
  static const lava = Color(0xFFE8361E);
  static const gold = Color(0xFFFFC24B);
  static const crystal = Color(0xFF5CF2FF);
  static const crystalViolet = Color(0xFFB46CFF);
  static const ice = Color(0xFF9FE3FF);
  static const cold = Color(0xFF3FA9F5);
  static const text = Color(0xFFFFF1E6);
  static const textDim = Color(0xFFC9A99A);

  /// Accent per world, used by cards and level tiles.
  static const worlds = [
    Color(0xFFFF7A2E),
    Color(0xFF7B6CFF),
    Color(0xFF52C8FF),
    Color(0xFFFF3D2E),
    Color(0xFFFFC24B),
  ];
}

ThemeData buildTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MagmaColors.magma,
      brightness: Brightness.dark,
      surface: MagmaColors.basalt,
    ),
    scaffoldBackgroundColor: MagmaColors.night,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: MagmaColors.text,
      displayColor: MagmaColors.text,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: MagmaColors.magma,
      thumbColor: MagmaColors.gold,
      inactiveTrackColor: MagmaColors.rockLight,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? MagmaColors.gold
            : MagmaColors.textDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? MagmaColors.magma
            : MagmaColors.rockLight,
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: MagmaColors.basalt),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(0xFF3A1A10),
      contentTextStyle: TextStyle(color: MagmaColors.text, fontWeight: FontWeight.w600),
      behavior: SnackBarBehavior.floating,
      shape: StadiumBorder(side: BorderSide(color: Color(0x88FF8A3D))),
    ),
  );
}
