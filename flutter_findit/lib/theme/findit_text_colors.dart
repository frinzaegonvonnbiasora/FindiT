import 'package:flutter/material.dart';

/// Brightness-aware typography & icon contrast tokens for Campus Meridian UI.
class FindItTextColors {
  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color primary(BuildContext context) =>
      _isDark(context) ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);

  static Color body(BuildContext context) =>
      _isDark(context) ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B);

  static Color secondary(BuildContext context) =>
      _isDark(context) ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

  static Color muted(BuildContext context) =>
      _isDark(context) ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  static Color accentText(BuildContext context) =>
      _isDark(context) ? const Color(0xFF38BDF8) : const Color(0xFF0057FF);
}
