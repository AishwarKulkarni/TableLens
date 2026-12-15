import 'package:flutter/material.dart';

class AppTypography {
  static const bodyFamily = 'Outfit';
  static const headingFamily = 'Fraunces';

  static const _heading = TextStyle(
    fontFamily: headingFamily,
    fontWeight: FontWeight.w600,
  );

  static const textTheme = TextTheme(
    displayLarge: _heading,
    displayMedium: _heading,
    displaySmall: _heading,
    headlineLarge: _heading,
    headlineMedium: _heading,
    headlineSmall: _heading,
    titleLarge: _heading,
  );
}
