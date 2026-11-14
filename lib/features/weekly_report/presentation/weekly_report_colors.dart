import 'package:flutter/material.dart';

/// Weekly report palette — "Growth · การ์ดของฉัน" theme from
/// weekly-report-overview.html (purple hero over the Growth card art).
abstract final class WeeklyReportColors {
  // Page + text
  static const page = Color(0xFFFFFFFF);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF3C2D51);
  static const muted = Color(0xFF756B80);
  static const line = Color(0xFFEAE3F1);
  static const soft = Color(0xFFF5F1FA);
  static const positive = Color(0xFF307447);

  // Accent (buttons, done days, progress)
  static const accent = Color(0xFF7854BC);
  static const accentText = Color(0xFFFFFFFF);

  // Icon tiles
  static const iconBackground = Color(0xFFF0E9F8);
  static const icon = Color(0xFF8261A4);

  // Hero (Growth card)
  static const hero = Color(0xFF7651B5);
  static const heroBorder = Color(0xFF8D6DC4);
  static const heroDates = Color(0xFFF4EDF9);
  static const heroFooter = Color(0xFFEEE5F8);
  static const summaryInk = Color(0xFF49355E);
  static const summaryNumber = Color(0xFF56347F);
  static const pill = Color(0xFFEEE6F6);
  static const pillInk = Color(0xFF69488B);
  static const pillIcon = Color(0xFF8360A6);

  // Aliases kept for the debug screen.
  static const primary = ink;
  static const secondary = muted;
  static const cta = accent;
  static const border = line;
  static const track = soft;
  static const chevron = muted;
}
