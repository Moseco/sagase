import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sagase/ui/widgets/vocab_list_item.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../../helpers/common/vocab_data.dart';

void main() {
  group('VocabListItemTest', () {
    Future<void> pumpVocabListItem(WidgetTester tester, Vocab vocab) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: VocabListItem(vocab: vocab)),
        ),
      );
    }

    testWidgets('Vocab with writing and reading', (tester) async {
      await pumpVocabListItem(tester, getVocabFall());

      expect(find.text('秋【あき】'), findsOne);
      expect(find.text('autumn; fall'), findsOne);
    });

    testWidgets('Vocab without writing', (tester) async {
      await pumpVocabListItem(tester, getVocabYes());

      expect(find.text('はい'), findsOne);
    });

    testWidgets('First reading belongs to another writing', (tester) async {
      await pumpVocabListItem(tester, getVocabReadingForOtherWriting());

      expect(find.text('泣き面【なきつら】'), findsOne);
    });

    testWidgets('First reading without kanji', (tester) async {
      await pumpVocabListItem(tester, getVocabReadingWithoutKanji());

      expect(find.text('菖蒲【あやめ】'), findsOne);
    });

    testWidgets('Usually kana vocab with first reading without kanji',
        (tester) async {
      await pumpVocabListItem(
        tester,
        getVocabUsuallyKanaReadingWithoutKanji(),
      );

      // Reading in the brackets is still the reading of the writing
      expect(find.text('儒艮【じゅごん】'), findsOne);
    });

    testWidgets('Vocab with only search-only writing', (tester) async {
      await pumpVocabListItem(tester, getVocabSearchOnlyWriting());

      expect(find.text('いらっしゃる'), findsOne);
    });
  });
}
