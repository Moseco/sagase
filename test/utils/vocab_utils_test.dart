import 'package:flutter_test/flutter_test.dart';
import 'package:sagase/utils/vocab_utils.dart';

import '../helpers/common/vocab_data.dart';

void main() {
  group('VocabUtilsTest', () {
    group('primaryReading', () {
      test('Vocab with a single writing and reading', () {
        expect(getVocab1().primaryReading.reading, 'いち');
      });

      test('Vocab without writings', () {
        expect(getVocabYes().primaryReading.reading, 'はい');
      });

      test('First reading belongs to another writing', () {
        final vocab = getVocabReadingForOtherWriting();

        expect(vocab.readings[0].reading, 'なきっつら');
        expect(vocab.primaryReading.reading, 'なきつら');
      });

      test('First reading without kanji', () {
        final vocab = getVocabReadingWithoutKanji();

        expect(vocab.readings[0].reading, 'アヤメ');
        expect(vocab.primaryReading.reading, 'あやめ');
      });

      test('Usually kana vocab with first reading without kanji', () {
        final vocab = getVocabUsuallyKanaReadingWithoutKanji();

        // Shown in kana so the first reading is used instead of the reading of the writing
        expect(vocab.primaryPairReading.reading, 'じゅごん');
        expect(vocab.primaryReading.reading, 'ジュゴン');
      });

      test('Usually kana vocab', () {
        expect(getVocabUsuallyKana().primaryReading.reading, 'なぜ');
      });

      test('First reading is a search-only form', () {
        final vocab = getVocabSearchOnlyReading();

        // Search-only reading is skipped even if marked as the primary pair
        expect(vocab.primaryPairReading.reading, 'ゐる');
        expect(vocab.primaryReading.reading, 'いる');
      });

      test('Vocab with only search-only writings', () {
        final vocab = getVocabSearchOnlyWriting();

        expect(vocab.writings, isNotNull);
        expect(vocab.primaryReading.reading, 'いらっしゃる');
      });
    });

    group('primaryWritingReading', () {
      test('Vocab without writings', () {
        expect(getVocabYes().primaryWritingReading.reading, 'はい');
      });

      test('First reading belongs to another writing', () {
        expect(
          getVocabReadingForOtherWriting().primaryWritingReading.reading,
          'なきつら',
        );
      });

      test('Usually kana vocab with first reading without kanji', () {
        expect(
          getVocabUsuallyKanaReadingWithoutKanji()
              .primaryWritingReading
              .reading,
          'じゅごん',
        );
      });

      test('First reading is a search-only form', () {
        expect(getVocabSearchOnlyReading().primaryWritingReading.reading, 'いる');
      });
    });
  });
}
