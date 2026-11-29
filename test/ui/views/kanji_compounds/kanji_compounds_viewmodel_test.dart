import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/ui/views/kanji_compounds/kanji_compounds_viewmodel.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../../../helpers/mocks.dart';

void main() {
  group('KanjiCompoundsViewModelTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    // Writings are given as (writing, is search-only form)
    Vocab createVocab(int id, List<(String, bool)> writings) {
      return Vocab(id: id, pos: null, common: false, frequencyScore: 0)
        ..writings = [
          for (int i = 0; i < writings.length; i++)
            VocabWriting(
              id: id * 10 + i,
              vocabId: id,
              writing: writings[i].$1,
              info: writings[i].$2 ? [WritingInfo.searchOnlyForm] : null,
              primaryPair: i == 0,
            ),
        ]
        ..readings = [
          VocabReading(
            id: id,
            vocabId: id,
            reading: 'よみ',
            readingRomaji: 'yomi',
            primaryPair: true,
          ),
        ]
        ..definitions = [
          VocabDefinition(
            id: id,
            vocabId: id,
            definition: 'definition',
            waseieigo: false,
          ),
        ];
    }

    test('Compounds are sorted by where the kanji appears', () async {
      final kanji = Kanji(
        id: '付'.kanjiCodePoint(),
        kanji: '付',
        meaning: 'adhere; attach; refer to; append',
        radical: '人',
        components: null,
        grade: KanjiGrade.fourth,
        strokeCount: 5,
        frequency: 322,
        jlpt: JlptLevel.n3,
        strokes: [],
        compounds: null,
      );

      final dictionaryService = getAndRegisterDictionaryService();
      when(dictionaryService.getVocabUsingKanji(any)).thenAnswer(
        (_) async => [
          // Only writing is a search-only form
          createVocab(1, [('ぐら付く', true)]),
          // Kanji is only in a search-only writing
          createVocab(2, [('気づく', false), ('気付く', true)]),
          // Kanji is in a writing that is not the primary one
          createVocab(3, [('着ける', false), ('付ける', false)]),
          // Kanji is in the primary writing
          createVocab(4, [('付く', false)]),
          // Primary writing is the kanji
          createVocab(5, [('付', false)]),
          // Primary writing is the kanji after skipping a search-only writing
          createVocab(6, [('附', true), ('付', false)]),
        ],
      );

      final viewModel = KanjiCompoundsViewModel(kanji);
      await viewModel.futureToRun();

      // Search-only writings are not shown so vocab only matching through them are last
      expect(viewModel.vocabList.map((e) => e.id), [5, 6, 4, 3, 1, 2]);
    });
  });
}
