import 'dart:async';

import 'package:async/async.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kana_kit/kana_kit.dart';
import 'package:sagase/app/app.dialogs.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/app/app.router.dart';
import 'package:sagase/services/mecab_service.dart';
import 'package:sagase/services/shared_preferences_service.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:sagase/services/digital_ink_service.dart';
import 'package:sagase/services/dictionary_service.dart';
import 'package:sagase/ui/views/home/home_viewmodel.dart';
import 'package:sagase/ui/views/search/utils/kanji_components.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class SearchViewModel extends FutureViewModel {
  static const _searchHistorySaveDelay = Duration(milliseconds: 500);

  final _dictionaryService = locator<DictionaryService>();
  final _navigationService = locator<NavigationService>();
  final _digitalInkService = locator<DigitalInkService>();
  final _snackbarService = locator<SnackbarService>();
  final _dialogService = locator<DialogService>();
  final _mecabService = locator<MecabService>();
  final _sharedPreferencesService = locator<SharedPreferencesService>();

  final _kanaKit = const KanaKit();

  String _searchString = '';
  String get searchString => _searchString;
  List<DictionaryItem>? searchResult;

  bool _searchRunning = false;
  CancelableOperation<(List<String>, Set<String>)>? _radicalOperation;

  InputMode _inputMode = InputMode.text;
  InputMode get inputMode => _inputMode;

  List<String> _handWritingResult = [];
  List<String> get handWritingResult => _handWritingResult;

  final Set<String> _selectedRadicals = {};
  Set<String> get selectedRadicals => _selectedRadicals;

  List<String> _radicalKanjiResult = [];
  List<String> get radicalKanjiResult => _radicalKanjiResult;

  Set<String> _viableRadicals = Set.of(allKanjiComponentSearchChars);
  Set<String> get viableRadicals => _viableRadicals;

  List<SearchHistoryItem> searchHistory = [];
  SearchHistoryItem? _currentSearchHistoryItem;
  SearchHistoryItem? _unsavedSearchHistoryItem;
  Timer? _searchHistorySaveTimer;

  SearchFilter _searchFilter = SearchFilter.vocab;
  SearchFilter get searchFilter => _searchFilter;

  void Function()? _onRequestKeyboardFocus;
  set onRequestKeyboardFocus(void Function() callback) {
    _onRequestKeyboardFocus = callback;
  }

  bool _promptAnalysis = false;
  bool get promptAnalysis => _promptAnalysis;

  XFile? _image;
  XFile? get image => _image;

  bool _ocrError = false;
  bool get ocrError => _ocrError;

  @override
  Future<void> futureToRun() async {
    await loadSearchHistory();
  }

  void navigateToVocab(Vocab vocab) {
    _navigationService.navigateTo(
      Routes.vocabView,
      arguments: VocabViewArguments(vocab: vocab),
    );
  }

  void navigateToKanji(Kanji kanji) {
    _navigationService.navigateTo(
      Routes.kanjiView,
      arguments: KanjiViewArguments(kanji: kanji),
    );
  }

  void searchOnChange(String value, {bool allowSkip = true}) {
    String stringToSearch = value.trim();
    if (stringToSearch == _searchString && allowSkip) return;
    _searchString = stringToSearch;

    if (_searchString.isNotEmpty) {
      _search();

      if (_currentSearchHistoryItem == null) {
        _currentSearchHistoryItem = SearchHistoryItem(
          id: searchHistory.isEmpty ? 0 : searchHistory[0].id + 1,
          searchText: _searchString,
        );
        searchHistory.insert(0, _currentSearchHistoryItem!);
        _scheduleSearchHistorySave(_currentSearchHistoryItem!);
      } else if (!_currentSearchHistoryItem!.searchText
          .startsWith(_searchString)) {
        _currentSearchHistoryItem =
            _currentSearchHistoryItem!.copyWith(searchText: _searchString);
        searchHistory[0] = _currentSearchHistoryItem!;
        _scheduleSearchHistorySave(_currentSearchHistoryItem!);
      }
    } else {
      _saveSearchHistoryItem();
      _currentSearchHistoryItem = null;
      _promptAnalysis = false;
      searchResult = null;
      notifyListeners();
    }
  }

  /// Searches for the current text. Queries can not be stopped once started, so
  /// only one search runs at a time to not have them queue up while typing.
  /// Text entered during a search is searched when it ends, skipping everything
  /// but the newest.
  Future<void> _search() async {
    if (_searchRunning || _searchString.isEmpty) return;
    _searchRunning = true;

    final query = _searchString;
    final filter = _searchFilter;
    bool isCurrent() => query == _searchString && filter == _searchFilter;

    try {
      final results = await _dictionaryService.searchDictionary(query, filter);
      bool promptAnalysis = false;

      if (filter == SearchFilter.vocab &&
          results.isEmpty &&
          !_kanaKit.isRomaji(query)) {
        for (final token in _mecabService.parseText(query)) {
          // Long text has many tokens, so stop if the results will not be used
          if (!isCurrent()) return;

          final tokenResults =
              await _dictionaryService.getVocabByJapaneseTextToken(token);

          if (tokenResults.isNotEmpty) {
            results.add(tokenResults[0]);
          }
        }

        promptAnalysis = results.isNotEmpty;
      }

      if (!isCurrent()) return;
      searchResult = results;
      _promptAnalysis = promptAnalysis;
      notifyListeners();
    } finally {
      _searchRunning = false;
      if (!isCurrent()) _search();
    }
  }

  Future<void> recognizeWriting(Ink ink) async {
    _handWritingResult = await _digitalInkService.recognizeWriting(ink);
    notifyListeners();
  }

  void searchHistoryItemSelected(SearchHistoryItem item) {
    _removeSearchHistoryItem(item);
    // Do the actual search
    searchOnChange(item.searchText);
    // The old item is already deleted, so do not wait to save the new one
    _saveSearchHistoryItem();
  }

  void searchHistoryItemDeleted(SearchHistoryItem item) {
    _removeSearchHistoryItem(item);
    notifyListeners();
  }

  void _removeSearchHistoryItem(SearchHistoryItem item) {
    // Avoid saving the item again after it is deleted
    if (item.id == _unsavedSearchHistoryItem?.id) {
      _unsavedSearchHistoryItem = null;
    }
    if (item.id == _currentSearchHistoryItem?.id) {
      _currentSearchHistoryItem = null;
    }
    // By id as the text may have changed since the list was last built
    searchHistory.removeWhere((e) => e.id == item.id);
    _dictionaryService.deleteSearchHistoryItem(item);
  }

  /// Saves the item once typing pauses instead of for every typed character.
  void _scheduleSearchHistorySave(SearchHistoryItem item) {
    _unsavedSearchHistoryItem = item;
    _searchHistorySaveTimer?.cancel();
    _searchHistorySaveTimer =
        Timer(_searchHistorySaveDelay, _saveSearchHistoryItem);
  }

  void _saveSearchHistoryItem() {
    _searchHistorySaveTimer?.cancel();
    final item = _unsavedSearchHistoryItem;
    if (item == null) return;
    _unsavedSearchHistoryItem = null;
    _dictionaryService.setSearchHistoryItem(item);
  }

  Future<void> loadSearchHistory() async {
    // The history was deleted or replaced, so do not add to it
    _unsavedSearchHistoryItem = null;
    searchHistory = await _dictionaryService.getSearchHistory();
    // An item created while loading could have the id of a loaded item
    _unsavedSearchHistoryItem = null;
    _currentSearchHistoryItem = null;
    notifyListeners();
  }

  Future<void> setSearchFilter() async {
    final response = await _dialogService.showCustomDialog(
      variant: DialogType.searchFilter,
      data: (_searchFilter, _sharedPreferencesService.getProperNounsEnabled()),
      barrierDismissible: true,
    );

    if (response?.data != null) {
      // Redo search if filter was changed
      bool redoSearch = _searchFilter != response!.data;
      _searchFilter = response.data;
      if (redoSearch) searchOnChange(_searchString, allowSkip: false);
    }
  }

  void navigateToTextAnalysis({String? text}) {
    if (text != null && _currentSearchHistoryItem != null) {
      _removeSearchHistoryItem(_currentSearchHistoryItem!);
    }

    _navigationService.navigateTo(
      Routes.textAnalysisView,
      arguments: TextAnalysisViewArguments(initialText: text),
    );
  }

  void navigateToProperNoun(ProperNoun properNoun) {
    _navigationService.navigateTo(
      Routes.properNounView,
      arguments: ProperNounViewArguments(properNoun: properNoun),
    );
  }

  void setInputMode(InputMode mode) {
    if (_inputMode == mode) return;

    if (mode == InputMode.handWriting) {
      if (!_digitalInkService.ready) {
        if (!_snackbarService.isSnackbarOpen) {
          _snackbarService.showSnackbar(
            message:
                'Hand writing detection is setting up. Please try again later.',
          );
        }
        return;
      }

      handWritingResult.clear();
    }

    _inputMode = mode;
    _image = null;
    _ocrError = false;
    clearSelectedRadicals();
    locator<HomeViewModel>().setShowNavigationBar(mode == InputMode.text);

    rebuildUi();
  }

  void toggleRadical(String radical) {
    if (_selectedRadicals.contains(radical)) {
      _selectedRadicals.remove(radical);
    } else {
      if (!_viableRadicals.contains(radical)) return;
      _selectedRadicals.add(radical);
    }

    _radicalOperation?.cancel();

    if (_selectedRadicals.isEmpty) {
      _radicalKanjiResult = [];
      _viableRadicals = Set.of(allKanjiComponentSearchChars);
      rebuildUi();
      return;
    }

    _radicalOperation = CancelableOperation.fromFuture(
      _fetchRadicalResults(_selectedRadicals.toList()),
    );

    _radicalOperation!.then((value) {
      _radicalKanjiResult = value.$1;
      _viableRadicals = value.$2;
      rebuildUi();
    });
  }

  Future<(List<String>, Set<String>)> _fetchRadicalResults(
    List<String> components,
  ) async {
    final result = await _dictionaryService.getKanjiWithComponents(components);
    return (result.kanji, result.validComponents.toSet());
  }

  void clearSelectedRadicals() {
    if (_selectedRadicals.isEmpty) return;
    _radicalOperation?.cancel();
    _selectedRadicals.clear();
    _radicalKanjiResult = [];
    _viableRadicals = Set.of(allKanjiComponentSearchChars);
    rebuildUi();
  }

  Future<void> handlePictureTaken(XFile image) async {
    _image = image;
    rebuildUi();
  }

  void handleImageError() {
    _image = null;
    _snackbarService.showSnackbar(message: 'Failed to process image');
    _ocrError = true;
    rebuildUi();
  }

  void handleTextSelected(String text) {
    searchOnChange(text);
  }

  void resetImage() {
    _image = null;
    _ocrError = false;
    rebuildUi();
  }

  void handleNavBarTap() {
    _onRequestKeyboardFocus?.call();
  }
}

enum InputMode {
  text,
  handWriting,
  ocr,
  radical,
}
