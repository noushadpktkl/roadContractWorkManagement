import 'package:flutter/services.dart';

/// Allows digits and at most one decimal point.
/// Use for: length, width, estimated units, actual units.
class DecimalInputFormatter extends TextInputFormatter {
  final int decimalRange;

  DecimalInputFormatter({this.decimalRange = 2});

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    // Allow empty (user clearing field)
    if (newValue.text.isEmpty) return newValue;

    // Single dot rule
    final dotCount = '.'.allMatches(newValue.text).length;
    if (dotCount > 1) return oldValue;

    // Regex: digits, optional dot, up to decimalRange digits after dot
    final pattern = RegExp(r'^\d*\.?\d{0,' + decimalRange.toString() + r'}$');
    if (!pattern.hasMatch(newValue.text)) return oldValue;

    return newValue;
  }
}

/// Allows only digits (no decimal, no minus).
/// Use for: workers count.
class IntegerInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    if (newValue.text.isEmpty) return newValue;
    if (!RegExp(r'^\d+$').hasMatch(newValue.text)) return oldValue;
    return newValue;
  }
}