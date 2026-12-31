import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/ui/views/kanji_compounds/kanji_compounds_viewmodel.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../../../helpers/common/kanji_data.dart';
import '../../../helpers/mocks.dart';

void main() {
  group('KanjiCompoundsViewModelTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    test('Gets all vocab and keeps their order', () async {
      final dictionaryService = getAndRegisterDictionaryService(
        getVocabUsingKanji: [
          for (final id in [3, 1, 2])
            Vocab(id: id, pos: null, common: false, frequencyScore: 0),
        ],
      );

      final viewModel = KanjiCompoundsViewModel(getKanji1());
      await viewModel.futureToRun();

      verify(dictionaryService.getVocabUsingKanji('一')).called(1);
      expect(viewModel.vocabList.map((e) => e.id), [3, 1, 2]);
    });
  });
}
