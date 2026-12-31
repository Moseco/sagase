import 'package:flutter/services.dart';
import 'package:sagase/utils/constants.dart' as constants;

/// Formatters for text typed in a search field.
final searchInputFormatters = <TextInputFormatter>[
  LengthLimitingTextInputFormatter(constants.searchQueryLimit),
  // iOS types curly quotes, which would not match the dictionary text
  FilteringTextInputFormatter.deny(
    RegExp(r'‘|’'),
    replacementString: '\'',
  ),
  FilteringTextInputFormatter.deny(
    RegExp(r'“|”'),
    replacementString: '"',
  ),
];

final _lineBreakRegExp = RegExp(r'[\r\n]+');
// Between characters used by English and other languages with a Latin alphabet
final _lineBreakBetweenWordsRegExp = RegExp(
  r'(?<=[!-~\u00C0-\u024F‘’“”])[\r\n]+(?=[!-~\u00C0-\u024F‘’“”])',
);

/// Formats text that is set directly in a search field, such as pasted text,
/// the same as if it was typed. Input formatters are not used for such text.
String formatSearchText(String text) {
  // Japanese continues on the next line without a space, but words do not
  final singleLine = text
      .replaceAll(_lineBreakBetweenWordsRegExp, ' ')
      .replaceAll(_lineBreakRegExp, '');

  var value = TextEditingValue(text: singleLine);
  for (final formatter in searchInputFormatters) {
    value = formatter.formatEditUpdate(TextEditingValue.empty, value);
  }
  return value.text;
}
