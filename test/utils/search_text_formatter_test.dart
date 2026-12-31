import 'package:flutter_test/flutter_test.dart';
import 'package:sagase/utils/constants.dart' as constants;
import 'package:sagase/utils/search_text_formatter.dart';

void main() {
  group('formatSearchText', () {
    test('Keeps regular text', () {
      for (final text in ['', 'ice cream', "mother's day", '食べる', 'カフェ']) {
        expect(formatSearchText(text), text);
      }
    });

    test('Straightens quotes', () {
      expect(formatSearchText('mother’s day'), "mother's day");
      expect(formatSearchText('‘cat’ “dog”'), '\'cat\' "dog"');
    });

    test('Limits the length', () {
      const limit = constants.searchQueryLimit;
      expect(formatSearchText('a' * limit), 'a' * limit);
      expect(formatSearchText('a' * (limit + 1)), 'a' * limit);
      expect(formatSearchText('猫' * 5000), '猫' * limit);
      // Characters made up of multiple code units are not split
      expect(formatSearchText('𠮟' * 5000), '𠮟' * limit);
    });

    test('Line breaks between words become a space', () {
      expect(formatSearchText('traffic\nlight'), 'traffic light');
      expect(formatSearchText('traffic\r\nlight'), 'traffic light');
      expect(formatSearchText('traffic\n\nlight'), 'traffic light');
      expect(formatSearchText('café\nélan'), 'café élan');
      expect(formatSearchText('red,\n(blue)'), 'red, (blue)');
      expect(formatSearchText('“cat”\n“dog”'), '"cat" "dog"');
    });

    test('Other line breaks are removed', () {
      expect(formatSearchText('交通\n信号'), '交通信号');
      expect(formatSearchText('交通\r\n信号'), '交通信号');
      expect(formatSearchText('カフェ\nで'), 'カフェで');
      expect(formatSearchText('traffic \nlight'), 'traffic light');
      expect(formatSearchText('\ntraffic light\n'), 'traffic light');
    });
  });
}
