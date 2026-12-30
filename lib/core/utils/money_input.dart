import 'package:flutter/services.dart';

/// Formats integer money input with dot thousand separators (e.g. 25500000 -> 25.500.000)
/// and keeps the cursor in the right place while typing, deleting or pasting.
class ThousandsSeparatorFormatter extends TextInputFormatter {
  const ThousandsSeparatorFormatter();

  static String format(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < normalized.length; i++) {
      if (i > 0 && (normalized.length - i) % 3 == 0) buffer.write('.');
      buffer.write(normalized[i]);
    }
    return buffer.toString();
  }

  /// Parses either a raw number or a dot-separated value into a number.
  static double parse(String text) => double.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  static int _cursorAfterDigits(String formatted, int digitCount) {
    if (digitCount <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted[i] != '.') {
        seen++;
        if (seen == digitCount) return i + 1;
      }
    }
    return formatted.length;
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final oldDigits = oldValue.text.replaceAll('.', '');
    final newDigits = newValue.text.replaceAll('.', '');
    final formatted = format(newValue.text);

    final offset = newValue.selection.baseOffset.clamp(0, newValue.text.length);
    final digitsBefore = newValue.text.substring(0, offset).replaceAll(RegExp(r'[^0-9]'), '').length;

    // Deleting a separator removes the digit next to it instead of stalling on the dot.
    if (newValue.text.length < oldValue.text.length &&
        oldDigits == newDigits &&
        offset < oldValue.text.length &&
        oldValue.text[offset] == '.') {
      final normalizedDigits = format(newDigits).replaceAll('.', '');
      final digitIndex = offset < oldValue.selection.baseOffset ? digitsBefore - 1 : digitsBefore;
      if (digitIndex >= 0 && digitIndex < normalizedDigits.length) {
        final updatedDigits = normalizedDigits.substring(0, digitIndex) + normalizedDigits.substring(digitIndex + 1);
        final backFormatted = format(updatedDigits);
        return TextEditingValue(
          text: backFormatted,
          selection: TextSelection.collapsed(offset: _cursorAfterDigits(backFormatted, digitIndex)),
        );
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: _cursorAfterDigits(formatted, digitsBefore)),
    );
  }
}
