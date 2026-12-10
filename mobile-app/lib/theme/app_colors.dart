import 'package:flutter/material.dart';

class AppColors {
  static const Color bg = Color(0xFF0D0805);
  static const Color surface = Color(0xFF1A110B);
  static const Color surfaceHigh = Color(0xFF261810);

  static const Color orange = Color(0xFFFF8A00);
  static const Color amber = Color(0xFFFFB627);

  static const Color text = Colors.white;
  static const Color textMuted = Color(0xFFBFAF9F);

  static const Color success = Color(0xFF3DDC84);
  static const Color danger = Color(0xFFFF4D4F);

  static const LinearGradient accentGradient = LinearGradient(
    colors: [amber, orange],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
