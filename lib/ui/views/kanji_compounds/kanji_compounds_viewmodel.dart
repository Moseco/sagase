import 'package:sagase/app/app.locator.dart';
import 'package:sagase/app/app.router.dart';
import 'package:sagase/services/dictionary_service.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class KanjiCompoundsViewModel extends FutureViewModel {
  final _navigationService = locator<NavigationService>();
  final _dictionaryService = locator<DictionaryService>();

  final Kanji kanji;

  late List<Vocab> vocabList;

  KanjiCompoundsViewModel(this.kanji);

  @override
  Future<void> futureToRun() async {
    vocabList = await _dictionaryService.getVocabUsingKanji(kanji.kanji);
  }

  void navigateToVocab(Vocab vocab, int index) {
    _navigationService.navigateTo(
      Routes.vocabView,
      arguments: VocabViewArguments(
        vocab: vocab,
        vocabListIndex: index,
        vocabList: vocabList,
      ),
    );
  }
}
