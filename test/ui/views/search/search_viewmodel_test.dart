import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/ui/views/search/search_viewmodel.dart';
import 'package:sagase/services/dictionary_service.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../../helpers/common/vocab_data.dart';
import '../../../helpers/mocks.dart';

void main() {
  group('SearchViewModelTest', () {
    const saveDelay = Duration(milliseconds: 500);
    final vocab1 = getVocab1();
    final vocab2 = getVocab2();

    late MockDictionaryService dictionaryService;
    // Texts in the order they were searched
    late List<String> searches;
    // Searches that have not finished yet
    late Map<String, Completer<List<DictionaryItem>>> running;

    setUp(() {
      registerServices();
      dictionaryService = getAndRegisterDictionaryService();
      searches = [];
      running = {};
      when(dictionaryService.getSearchHistory()).thenAnswer((_) async => []);
      when(dictionaryService.setSearchHistoryItem(any))
          .thenAnswer((_) async {});
      when(dictionaryService.deleteSearchHistoryItem(any))
          .thenAnswer((_) async {});
      when(dictionaryService.searchDictionary(any, any)).thenAnswer((call) {
        final text = call.positionalArguments[0] as String;
        searches.add(text);
        return (running[text] = Completer()).future;
      });
    });
    tearDown(() => unregisterServices());

    Future<void> finishSearch(String text, List<DictionaryItem> result) async {
      running.remove(text)!.complete(result);
      await pumpEventQueue();
    }

    List<String> savedTexts() =>
        verify(dictionaryService.setSearchHistoryItem(captureAny))
            .captured
            .map((e) => (e as SearchHistoryItem).searchText)
            .toList();

    group('Search', () {
      test('First text is searched without waiting', () async {
        final viewModel = SearchViewModel();
        viewModel.searchOnChange('t');
        expect(searches, ['t']);

        await finishSearch('t', [vocab1]);
        expect(viewModel.searchResult, [vocab1]);
      });

      test('Only the newest text is searched after a running search', () async {
        final viewModel = SearchViewModel();
        for (final text in ['t', 'ta', 'tab', 'tabe']) {
          viewModel.searchOnChange(text);
        }
        expect(searches, ['t']);

        // Result is for text that is no longer in the search field
        await finishSearch('t', [vocab1]);
        expect(viewModel.searchResult, null);
        expect(searches, ['t', 'tabe']);

        await finishSearch('tabe', [vocab2]);
        expect(viewModel.searchResult, [vocab2]);
        expect(searches, ['t', 'tabe']);
      });

      test('Clearing during a search ignores its result', () async {
        final viewModel = SearchViewModel();
        viewModel.searchOnChange('t');
        viewModel.searchOnChange('');

        await finishSearch('t', [vocab1]);
        expect(viewModel.searchResult, null);
        expect(searches, ['t']);

        viewModel.searchOnChange('m');
        await finishSearch('m', [vocab2]);
        expect(viewModel.searchResult, [vocab2]);
      });

      test('Going back to the text being searched uses its result', () async {
        final viewModel = SearchViewModel();
        viewModel.searchOnChange('t');
        viewModel.searchOnChange('ta');
        viewModel.searchOnChange('t');

        await finishSearch('t', [vocab1]);
        expect(viewModel.searchResult, [vocab1]);
        expect(searches, ['t']);
      });

      test('Changing filter during a search uses the new filter', () async {
        final dialogService = getAndRegisterDialogService();
        getAndRegisterSharedPreferencesService();
        when(dialogService.showCustomDialog(
          variant: anyNamed('variant'),
          data: anyNamed('data'),
          barrierDismissible: anyNamed('barrierDismissible'),
        )).thenAnswer((_) async => DialogResponse(data: SearchFilter.kanji));

        final viewModel = SearchViewModel();
        viewModel.searchOnChange('t');
        await viewModel.setSearchFilter();

        await finishSearch('t', [vocab1]);
        expect(viewModel.searchResult, null);
        verify(dictionaryService.searchDictionary('t', SearchFilter.kanji))
            .called(1);

        await finishSearch('t', [vocab2]);
        expect(viewModel.searchResult, [vocab2]);
      });

      test('Newest text is searched after a search fails', () async {
        final errors = <Object>[];
        late SearchViewModel viewModel;
        runZonedGuarded(() {
          viewModel = SearchViewModel();
          viewModel.searchOnChange('t');
          viewModel.searchOnChange('ta');
        }, (error, _) => errors.add(error));

        running.remove('t')!.completeError(StateError('failed'));
        await pumpEventQueue();
        expect(errors, [isStateError]);

        await finishSearch('ta', [vocab1]);
        expect(viewModel.searchResult, [vocab1]);
      });

      group('Text with multiple words', () {
        const text = '猫が魚を食べる';
        const words = ['猫', 'が', '魚', 'を', '食べる'];
        // Words in the order they were looked up
        late List<String> lookups;
        // Lookup that has not finished yet
        late Completer<List<Vocab>> runningLookup;

        setUp(() {
          getAndRegisterMecabService(parseTextList: [
            [
              for (final word in words)
                JapaneseTextToken(
                  original: word,
                  base: word,
                  baseReading: word,
                  rubyTextPairs: [RubyTextPair(writing: word)],
                ),
            ],
          ]);
          lookups = [];
          when(dictionaryService.getVocabByJapaneseTextToken(any))
              .thenAnswer((call) {
            lookups
                .add((call.positionalArguments[0] as JapaneseTextToken).base);
            return (runningLookup = Completer()).future;
          });
        });

        Future<void> finishLookup(List<Vocab> result) async {
          runningLookup.complete(result);
          await pumpEventQueue();
        }

        test('All words are looked up', () async {
          final viewModel = SearchViewModel();
          viewModel.searchOnChange(text);
          await finishSearch(text, []);

          await finishLookup([vocab1]);
          for (int i = 0; i < 3; i++) {
            await finishLookup([]);
          }
          expect(viewModel.searchResult, null);
          await finishLookup([vocab2]);

          expect(lookups, words);
          expect(viewModel.searchResult, [vocab1, vocab2]);
          expect(viewModel.promptAnalysis, true);
        });

        test('Remaining words are not looked up for old text', () async {
          final viewModel = SearchViewModel();
          viewModel.searchOnChange(text);
          await finishSearch(text, []);
          await finishLookup([vocab1]);
          expect(lookups, ['猫', 'が']);

          viewModel.searchOnChange('');
          viewModel.searchOnChange('neko');
          expect(searches, [text]);

          await finishLookup([vocab1]);
          expect(lookups, ['猫', 'が']);
          expect(viewModel.searchResult, null);
          expect(searches, [text, 'neko']);

          await finishSearch('neko', [vocab2]);
          expect(viewModel.searchResult, [vocab2]);
          expect(viewModel.promptAnalysis, false);
        });
      });
    });

    group('Search history', () {
      testWidgets('Saved once when typing pauses', (tester) async {
        final viewModel = SearchViewModel();
        for (final text in ['t', 'ta', 'tab', 'tabe']) {
          viewModel.searchOnChange(text);
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(viewModel.searchHistory.single.searchText, 'tabe');
        verifyNever(dictionaryService.setSearchHistoryItem(any));

        await tester.pump(saveDelay);
        expect(savedTexts(), ['tabe']);
      });

      testWidgets('Saved immediately when clearing', (tester) async {
        final viewModel = SearchViewModel();
        viewModel.searchOnChange('taberu');
        viewModel.searchOnChange('');
        expect(savedTexts(), ['taberu']);

        // The next search is a new item
        viewModel.searchOnChange('mother');
        await tester.pump(saveDelay);
        expect(savedTexts(), ['mother']);
        expect(
          viewModel.searchHistory.map((e) => e.searchText),
          ['mother', 'taberu'],
        );
      });

      testWidgets('Selected item is saved again immediately', (tester) async {
        const item = SearchHistoryItem(id: 3, searchText: 'taberu');
        final viewModel = SearchViewModel()..searchHistory = [item];
        viewModel.searchHistoryItemSelected(item);
        verify(dictionaryService.deleteSearchHistoryItem(item)).called(1);
        expect(savedTexts(), ['taberu']);
        expect(viewModel.searchHistory.single.searchText, 'taberu');
      });

      testWidgets('Deleted item is not saved afterwards', (tester) async {
        final viewModel = SearchViewModel();
        viewModel.searchOnChange('taberu');
        viewModel.searchHistoryItemDeleted(viewModel.searchHistory.single);

        await tester.pump(saveDelay);
        verifyNever(dictionaryService.setSearchHistoryItem(any));
        expect(viewModel.searchHistory, isEmpty);
      });

      testWidgets('Typing after deleting the item creates a new item',
          (tester) async {
        const older = SearchHistoryItem(id: 3, searchText: 'mother');
        final viewModel = SearchViewModel()..searchHistory = [older];
        viewModel.searchOnChange('t');
        final item = viewModel.searchHistory.first;
        // The list is not rebuilt for this, so it still has the item above
        viewModel.searchOnChange('ta');
        viewModel.searchHistoryItemDeleted(item);
        expect(viewModel.searchHistory, [older]);

        viewModel.searchOnChange('tab');
        await tester.pump(saveDelay);
        expect(savedTexts(), ['tab']);
        expect(
          viewModel.searchHistory.map((e) => e.searchText),
          ['tab', 'mother'],
        );
      });

      testWidgets('Text opened in analysis is not saved', (tester) async {
        final viewModel = SearchViewModel();
        viewModel.searchOnChange('食べた');
        viewModel.navigateToTextAnalysis(text: '食べた');

        await tester.pump(saveDelay);
        verifyNever(dictionaryService.setSearchHistoryItem(any));
        expect(viewModel.searchHistory, isEmpty);
      });

      testWidgets('Reloading deleted history does not save to it',
          (tester) async {
        final viewModel = SearchViewModel();
        viewModel.searchOnChange('taberu');
        await viewModel.loadSearchHistory();

        await tester.pump(saveDelay);
        verifyNever(dictionaryService.setSearchHistoryItem(any));
        expect(viewModel.searchHistory, isEmpty);
      });

      testWidgets('Typing while loading does not overwrite a loaded item',
          (tester) async {
        const loaded = SearchHistoryItem(id: 0, searchText: 'mother');
        when(dictionaryService.getSearchHistory())
            .thenAnswer((_) async => [loaded]);
        final viewModel = SearchViewModel();
        final loading = viewModel.loadSearchHistory();
        viewModel.searchOnChange('t');
        await loading;

        await tester.pump(saveDelay);
        verifyNever(dictionaryService.setSearchHistoryItem(any));

        viewModel.searchOnChange('ta');
        await tester.pump(saveDelay);
        verify(dictionaryService.setSearchHistoryItem(
          const SearchHistoryItem(id: 1, searchText: 'ta'),
        )).called(1);
      });
    });
  });
}
