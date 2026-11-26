import 'package:audit_core/audit_core.dart';
import 'package:material_ui/material_ui.dart';

/// Colour for an option's tone. Never the ONLY signal: chips also show text,
/// and results show icons + words (colour-blind friendly).
Color toneColor(OptionTone? tone, ColorScheme scheme) {
  final dark = scheme.brightness == Brightness.dark;
  return switch (tone) {
    OptionTone.good => dark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
    OptionTone.bad => scheme.error,
    OptionTone.warn => dark ? const Color(0xFFFFB74D) : const Color(0xFFB26A00),
    _ => scheme.primary,
  };
}

/// Colour stored on a grade band, e.g. "#15803d".
Color hexColor(String hex, {Color fallback = Colors.grey}) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return value == null ? fallback : Color(0xFF000000 | value);
}
