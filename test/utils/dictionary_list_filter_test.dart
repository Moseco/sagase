import 'package:flutter_test/flutter_test.dart';
import 'package:kana_kit/kana_kit.dart';
import 'package:sagase/utils/dictionary_list_filter.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../helpers/common/grammar_data.dart';
import '../helpers/common/kanji_data.dart';

/// Search forms are set the same way as in the dictionary.
String _searchForm(String text) =>
    const KanaKit().toHiragana(text.toLowerCase().romajiToHalfWidth());

Vocab _vocab(
  int id, {
  required List<String> writings,
  required List<(String, String)> readings,
  required List<String> definitions,
}) {
  return Vocab(id: id, pos: null, common: true, frequencyScore: 0)
    ..writings = [
      for (final (i, writing) in writings.indexed)
        VocabWriting(
          id: id * 10 + i,
          vocabId: id,
          writing: writing,
          writingSearchForm: _searchForm(writing),
          primaryPair: i == 0,
        ),
    ]
    ..readings = [
      for (final (i, (reading, romaji)) in readings.indexed)
        VocabReading(
          id: id * 10 + i,
          vocabId: id,
          reading: reading,
          readingSearchForm: _searchForm(reading),
          readingRomaji: romaji,
          primaryPair: i == 0,
        ),
    ]
    ..definitions = [
      for (final (i, definition) in definitions.indexed)
        VocabDefinition(
          id: id * 10 + i,
          vocabId: id,
          definition: definition,
          waseieigo: false,
        ),
    ];
}

void main() {
  final taberu = _vocab(
    1,
    writings: ['食べる', '喰べる'],
    readings: [('たべる', 'taberu')],
    definitions: ['to eat', 'to live on (e.g. a salary)'],
  );
  final washoku = _vocab(
    2,
    writings: ['和食'],
    readings: [('わしょく', 'washoku')],
    definitions: ['Japanese food; Japanese cuisine'],
  );
  final tshirt = _vocab(
    3,
    writings: ['Ｔシャツ'],
    readings: [('ティーシャツ', 'tiishatsu')],
    definitions: ['T-shirt; tee shirt'],
  );
  final cafe = _vocab(
    4,
    writings: [],
    readings: [('カフェ', 'kafe')],
    definitions: ['café; coffee shop'],
  );
  final vocabList = [taberu, washoku, tshirt, cafe];

  const filter = DictionaryListFilter();

  List<int> vocabIds(String query) =>
      filter.filterVocab(vocabList, query).map((e) => e.id).toList();

  group('DictionaryListFilter vocab', () {
    test('empty query returns everything', () {
      expect(vocabIds(''), [1, 2, 3, 4]);
      expect(vocabIds('   '), [1, 2, 3, 4]);
    });

    test('kanji anywhere in a writing', () {
      expect(vocabIds('食'), [1, 2]);
      expect(vocabIds('喰'), [1]);
    });

    test('kana anywhere in a reading, katakana and hiragana alike', () {
      expect(vocabIds('しょく'), [2]);
      expect(vocabIds('ショク'), [2]);
      expect(vocabIds('しゃつ'), [3]);
      expect(vocabIds('かふぇ'), [4]);
      // Typed as hiragana before being converted by the keyboard
      expect(vocabIds('てぃーしゃつ'), [3]);
    });

    test('mixed latin and kana', () {
      expect(vocabIds('Tシャツ'), [3]);
      expect(vocabIds('Ｔシャツ'), [3]);
    });

    test('romaji matches the start of a reading', () {
      expect(vocabIds('tabe'), [1]);
      expect(vocabIds('TABE'), [1]);
      expect(vocabIds('tabē'), [1]);
      expect(vocabIds('shoku'), isEmpty);
    });

    test('romaji with and without an apostrophe after ん', () {
      final friday = _vocab(
        5,
        writings: ['金曜日'],
        readings: [('きんようび', 'kinyoubi')],
        definitions: ['Friday'],
      );
      final unknown = _vocab(
        6,
        writings: ['知らない'],
        readings: [('しらない', 'shiranai')],
        definitions: ["I don't know"],
      );
      List<int> ids(String query) => const DictionaryListFilter()
          .filterVocab([friday, unknown], query)
          .map((e) => e.id)
          .toList();

      expect(ids('kinyoubi'), [5]);
      expect(ids("kin'youbi"), [5]);
      expect(ids("kin'you"), [5]);
      expect(ids("don't"), [6]);
    });

    test('romaji with and without a hyphen for a long vowel', () {
      final ramen = _vocab(
        5,
        writings: ['拉麺'],
        readings: [('ラーメン', 'raamen'), ('らーめん', 'raamen')],
        definitions: ['ramen'],
      );
      final email = _vocab(
        6,
        writings: ['電子メール'],
        readings: [('でんしメール', 'denshimeeru')],
        definitions: ['e-mail'],
      );
      List<int> ids(String query) => const DictionaryListFilter()
          .filterVocab([ramen, email], query)
          .map((e) => e.id)
          .toList();

      expect(ids('raamen'), [5]);
      expect(ids('ra-men'), [5]);
      expect(ids('ra-'), [5]);
      expect(ids('e-mail'), [6]);
    });

    test('english matches the start of definition words', () {
      expect(vocabIds('eat'), [1]);
      expect(vocabIds('japanese cui'), [2]);
      expect(vocabIds('japanese shirt'), isEmpty);
      expect(vocabIds('coffee'), [4]);
      expect(vocabIds('shirt'), [3]);
    });

    test('full width latin', () {
      expect(vocabIds('ｅａｔ'), [1]);
      expect(vocabIds('ｊａｐａｎｅｓｅ　ｃｕｉ'), [2]);
      expect(vocabIds('japanese　cui'), [2]);
      expect(vocabIds('　'), [1, 2, 3, 4]);
    });

    test('digits and symbols are not ignored in latin queries', () {
      expect(vocabIds('ta'), [1]);
      expect(vocabIds('3ta'), isEmpty);
      expect(vocabIds('ta++'), isEmpty);
    });

    test('keeps list order', () {
      expect(
        filter.filterVocab([washoku, taberu], '食').map((e) => e.id),
        [2, 1],
      );
    });

    group('by tokens', () {
      JapaneseTextToken token(String base, {PartOfSpeech? pos}) =>
          JapaneseTextToken(
            original: base,
            base: base,
            baseReading: base,
            rubyTextPairs: [RubyTextPair(writing: base)],
            pos: pos,
          );

      List<int> tokenIds(List<Vocab> list, List<JapaneseTextToken> tokens) =>
          filter.filterVocabByTokens(list, tokens).map((e) => e.id).toList();

      test('base form in writing or reading', () {
        expect(tokenIds(vocabList, [token('食べる')]), [1]);
        expect(tokenIds(vocabList, [token('たべる')]), [1]);
        expect(tokenIds(vocabList, [token('食')]), isEmpty);
      });

      test('ordered by tokens without duplicates', () {
        expect(
          tokenIds(vocabList, [token('和食'), token('食べる'), token('たべる')]),
          [2, 1],
        );
      });

      test('particles and auxiliaries are skipped', () {
        final ha = _vocab(
          5,
          writings: ['歯'],
          readings: [('は', 'ha')],
          definitions: ['tooth'],
        );
        expect(tokenIds([ha], [token('は')]), [5]);
        expect(
          tokenIds([
            ha
          ], [
            token('は', pos: PartOfSpeech.particle),
            token('は', pos: PartOfSpeech.auxiliary),
          ]),
          isEmpty,
        );
      });
    });
  });

  group('DictionaryListFilter kanji', () {
    final kanjiList = [getKanji1(), getKanjiBasic()];

    List<String> kanji(String query) =>
        filter.filterKanji(kanjiList, query).map((e) => e.kanji).toList();

    test('character', () {
      expect(kanji('探'), ['探']);
      expect(kanji('探す'), ['探']);
    });

    test('readings', () {
      expect(kanji('さぐ'), ['探']);
      expect(kanji('タン'), ['探']);
      expect(kanji('tan'), ['探']);
    });

    test('meaning', () {
      expect(kanji('look for'), ['探']);
      expect(kanji('one'), ['一']);
      expect(kanji('radical'), ['一']);
    });
  });

  group('DictionaryListFilter grammar', () {
    final grammarList = [
      getGrammar1(),
      Grammar(
        id: 4,
        form: '〜ている',
        meaning: 'ongoing action; resulting state',
        jlptLevel: 5,
        exampleJapanese: '',
        exampleEnglish: '',
      ),
      Grammar(
        id: 5,
        form: '方[ほう]がいい',
        meaning: 'had better',
        jlptLevel: 4,
        exampleJapanese: '',
        exampleEnglish: '',
      ),
    ];

    List<int> grammar(String query) =>
        filter.filterGrammar(grammarList, query).map((e) => e.id).toList();

    test('form', () {
      expect(grammar('たい'), [3]);
      expect(grammar('ている'), [4]);
      expect(grammar('方がいい'), [5]);
    });

    test('tilde does not have to be typed', () {
      for (final tilde in ['〜', '～', '~']) {
        expect(grammar('$tildeたい'), [3]);
        expect(grammar('$tildeている'), [4]);
        expect(grammar('${tilde}tai'), [3]);
        // Everything is shown as if nothing was typed
        expect(grammar(tilde), [3, 4, 5]);
      }
    });

    test('reading of a form with kanji', () {
      expect(grammar('ほうがいい'), [5]);
      expect(grammar('ホウ'), [5]);
    });

    test('romaji anywhere in a form', () {
      expect(grammar('tai'), [3]);
      expect(grammar('teiru'), [4]);
      expect(grammar('te iru'), [4]);
      expect(grammar('te　iru'), [4]);
      expect(grammar('hougaii'), [5]);
      expect(grammar('hou ga ii'), [5]);
      expect(grammar('iru'), [4]);
    });

    bool matches(String form, String query) => filter.filterGrammar([
          Grammar(
            id: 1,
            form: form,
            meaning: '',
            jlptLevel: 1,
            exampleJapanese: '',
            exampleEnglish: '',
          ),
        ], query).isNotEmpty;

    test('tilde inside a form can be left out', () {
      expect(matches('〜ば〜ほど', '~ば~ほど'), isTrue);
      expect(matches('〜ば〜ほど', 'ばほど'), isTrue);
      expect(matches('とても〜ない', 'ても'), isTrue);
    });

    test('alternatives are not joined', () {
      expect(matches('ここ・そこ・あそこ', 'そこ'), isTrue);
      expect(matches('ここ・そこ・あそこ', 'ここ・そこ'), isTrue);
      expect(matches('ここ・そこ・あそこ', 'こそ'), isFalse);
    });

    test('brackets around optional text can be left out', () {
      for (final query in ['られる', '~られる', 'れる', '（ら）れる']) {
        expect(matches('〜（ら）れる', query), isTrue, reason: query);
      }
    });

    test('optional text in brackets can be left out', () {
      for (final tilde in ['〜', '～', '~']) {
        expect(matches('〜（ら）れる', '$tildeれる'), isTrue);
        expect(matches('〜（さ）せる', '$tildeせる'), isTrue);
        expect(matches('〜（さ）せられる', '$tildeせられる'), isTrue);
        expect(matches('〜（よ）う', '$tildeう'), isTrue);
      }
      expect(matches('〜んがため（に）', '〜んがため'), isTrue);
    });

    test('romaji of each part of a form', () {
      expect(matches('〜ば〜ほど', 'ba'), isTrue);
      expect(matches('〜ば〜ほど', 'hodo'), isTrue);
      expect(matches('〜ば〜ほど', 'bahodo'), isTrue);
      expect(matches('ごとき・ごとく', 'gotoku'), isTrue);
      expect(matches('ごとき・ごとく', 'gotokigotoku'), isFalse);
      expect(matches('〜（ら）れる', 'rareru'), isTrue);
      expect(matches('〜（ら）れる', 'reru'), isTrue);
      expect(matches('何[なに]か・ 誰[だれ]か', 'dareka'), isTrue);
    });

    test('meaning', () {
      expect(grammar('want'), [3]);
      expect(grammar('state'), [4]);
      expect(grammar('better'), [5]);
    });
  });
}
