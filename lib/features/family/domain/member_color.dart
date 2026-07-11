import 'package:flutter/material.dart';

/// Parses a hex color string like "#009688" or "009688" into a [Color].
/// Falls back to teal if the string is malformed.
Color colorFromHex(String hex) {
  var value = hex.trim();
  if (value.startsWith('#')) value = value.substring(1);
  if (value.length == 6) value = 'FF$value';
  final parsed = int.tryParse(value, radix: 16);
  if (parsed == null) return const Color(0xFFC2694B);
  return Color(parsed);
}
