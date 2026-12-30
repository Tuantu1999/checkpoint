import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:checkpoint_app/core/utils/money_input.dart';

void main() {
  const formatter = ThousandsSeparatorFormatter();

  TextEditingValue type(TextEditingValue value, String char) {
    final offset = value.selection.baseOffset;
    return formatter.formatEditUpdate(
      value,
      TextEditingValue(
        text: value.text.substring(0, offset) + char + value.text.substring(offset),
        selection: TextSelection.collapsed(offset: offset + char.length),
      ),
    );
  }

  test('formats and parses dot-separated amounts', () {
    expect(ThousandsSeparatorFormatter.format('25500000'), '25.500.000');
    expect(ThousandsSeparatorFormatter.format('500000'), '500.000');
    expect(ThousandsSeparatorFormatter.format('999'), '999');
    expect(ThousandsSeparatorFormatter.format('0'), '0');
    expect(ThousandsSeparatorFormatter.format('0000'), '0');
    expect(ThousandsSeparatorFormatter.format(''), '');
    expect(ThousandsSeparatorFormatter.parse('25.500.000'), 25500000);
    expect(ThousandsSeparatorFormatter.parse('25500000'), 25500000);
    expect(ThousandsSeparatorFormatter.parse(''), 0);
  });

  test('typing digit by digit inserts dots and preserves end cursor', () {
    var value = const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0));
    for (final digit in '25500000'.split('')) {
      value = type(value, digit);
      expect(value.selection.baseOffset, value.text.length);
    }
    expect(value.text, '25.500.000');
  });

  test('backspacing over a separator removes the preceding digit', () {
    final current = const TextEditingValue(text: '25.500.000', selection: TextSelection.collapsed(offset: 8));
    // Cursor right after "25.", i.e. offset 3; deleting the dot yields "25500000" with offset 2.
    final afterDotDelete = formatter.formatEditUpdate(
      const TextEditingValue(text: '25.500.000', selection: TextSelection.collapsed(offset: 3)),
      const TextEditingValue(text: '25500000', selection: TextSelection.collapsed(offset: 2)),
    );
    expect(afterDotDelete.text, '2.500.000');
    expect(afterDotDelete.selection.baseOffset, 1);
    expect(current.text, '25.500.000');
  });
}
