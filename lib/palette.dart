import 'package:flutter/material.dart';

/// The colours of the artwork, the mask and the sunset behind it: pale by day, deep at night. In the
/// themes, `primary` marks the selected row or button and `onPrimary` is the text on it.
abstract final class Palette
{
  static const Color plum = Color(0xFF2B1B4D);
  static const Color violet = Color(0xFF3D2C66);
  static const Color ink = Color(0xFF0E0A17);
  static const Color pink = Color(0xFFFF6B95);

  static final ThemeData day = _theme(const ColorScheme.light(
    primary: plum,
    onPrimary: Colors.white,
    surface: Color(0xFFFCE9EA),
    onSurface: plum,
    outline: Color(0xFFB39DB5),
  ));

  static final ThemeData night = _theme(const ColorScheme.dark(
    primary: Colors.white,
    onPrimary: ink,
    surface: Color(0xFF1A1129),
    onSurface: Colors.white,
    outline: Color(0xFF6A5F82),
  ));

  static ThemeData _theme(ColorScheme colors) => ThemeData(
    useMaterial3: true,
    fontFamily: 'Rubik',
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
  );
}
