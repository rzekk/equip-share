import 'package:flutter/material.dart';

/// Кольорова палітра з Figma-макетів (лабораторна робота №2).
abstract final class AppColors {
  static const Color primary = Color(0xFF2563EB);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color primaryBorder = Color(0xFFDBEAFE);

  static const Color background = Color(0xFFF3F5F9);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE2E8F0);

  static const Color text = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);

  static const Color successBg = Color(0xFFDCFCE7);
  static const Color successFg = Color(0xFF15803D);
  static const Color warningBg = Color(0xFFFFEDD5);
  static const Color warningFg = Color(0xFFC2410C);
  static const Color danger = Color(0xFFDC2626);
}
