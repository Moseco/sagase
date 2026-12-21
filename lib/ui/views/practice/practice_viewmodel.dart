import 'dart:collection';
import 'dart:math';

import 'package:sagase/app/app.dialogs.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/services/shared_preferences_service.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

/// Base view model for practice tools that go through a deck of items.
///
/// Wrong answers are put back into the deck based on the flashcard distance
/// setting and the session ends once every item has been answered correctly.
/// Typed answers are checked with [isCorrectAnswer] and a wrong typed answer
/// shows the correct answer until the user submits again. A correct typed
/// answer does the same if [showAnswerWhenCorrect] is true. An empty typed
/// answer sets [skipPending] and submitting an empty answer again skips the
/// item, which shows the correct answer and counts as a wrong answer. Typing
/// anything in between should call [cancelSkip]. If [rapidModeEnabled] is true,
/// the view should submit a typed answer as soon as [isCurrentAnswerCorrect]
/// returns true for it. A correct answer is then shown for [rapidModeDelay]
/// before the view should call [autoAdvance], or not shown at all if there is
/// no delay.
abstract class PracticeViewModel<T> extends BaseViewModel {
  final navigationService = locator<NavigationService>();
  final dialogService = locator<DialogService>();
  final sharedPreferencesService = locator<SharedPreferencesService>();

  final Random random;

  bool _showingAnswer = false;
  bool get showingAnswer => _showingAnswer;

  bool _answerCorrect = false;
  bool get answerCorrect => _answerCorrect;

  bool _skipPending = false;
  bool get skipPending => _skipPending;

  List<T> _allItems = [];
  List<T> get allItems => _allItems;
  final List<T> activeItems = [];

  final ListQueue<T> _undoList = ListQueue<T>();
  bool get canUndo => _undoList.isNotEmpty;

  late bool _rapidModeEnabled;
  bool get rapidModeEnabled => _rapidModeEnabled;

  Duration get rapidModeDelay =>
      Duration(milliseconds: sharedPreferencesService.getRapidModeDelay());

  PracticeViewModel({int? randomSeed}) : random = Random(randomSeed) {
    _rapidModeEnabled = sharedPreferencesService.getRapidModeEnabled();
  }

  /// Creates the items for a new session.
  List<T> createItems();

  /// Returns whether [answer] is a correct typed answer for [item].
  bool isCorrectAnswer(T item, String answer);

  /// Description shown in the dialog when all items are completed.
  String get finishedDescription;

  /// Whether a correct typed answer shows the answer before moving on. Only
  /// used outside of rapid mode, where [rapidModeDelay] decides it instead.
  bool get showAnswerWhenCorrect => false;

  void startSession() {
    _allItems = createItems();
    activeItems
      ..clear()
      ..addAll(_allItems)
      ..shuffle(random);
    _undoList.clear();
    _showingAnswer = false;
    _skipPending = false;
    notifyListeners();
  }

  void resetAnswerState() {
    _showingAnswer = false;
    _skipPending = false;
    _undoList.clear();
  }

  bool isCurrentAnswerCorrect(String answer) =>
      activeItems.isNotEmpty && isCorrectAnswer(activeItems[0], answer);

  Future<void> submitAnswer(String answer) async {
    if (activeItems.isEmpty) return;

    if (_showingAnswer) {
      _showingAnswer = false;
      return answerItem(_answerCorrect);
    }

    if (answer.trim().isEmpty) {
      // The first empty answer only asks for confirmation so that an
      // accidental double submit does not skip the item
      if (_skipPending) {
        _skipPending = false;
        _answerCorrect = false;
        _showingAnswer = true;
      } else {
        _skipPending = true;
      }
      notifyListeners();
      return;
    }

    _skipPending = false;
    _answerCorrect = isCurrentAnswerCorrect(answer);
    final showCorrectAnswer = rapidModeEnabled
        ? rapidModeDelay > Duration.zero
        : showAnswerWhenCorrect;
    if (_answerCorrect && !showCorrectAnswer) {
      return answerItem(true);
    }

    _showingAnswer = true;
    notifyListeners();
  }

  Future<void> autoAdvance() async {
    if (!_rapidModeEnabled || !_showingAnswer || !_answerCorrect) return;
    _showingAnswer = false;
    return answerItem(true);
  }

  void toggleRapidMode() {
    _rapidModeEnabled = !_rapidModeEnabled;
    sharedPreferencesService.setRapidModeEnabled(_rapidModeEnabled);
    notifyListeners();
  }

  Future<void> editRapidModeDelay() async {
    await dialogService.showCustomDialog(
      variant: DialogType.rapidModeDelay,
      barrierDismissible: true,
    );
    notifyListeners();
  }

  void cancelSkip() {
    if (!_skipPending) return;
    _skipPending = false;
    notifyListeners();
  }

  void retryAnswer() {
    if (!_showingAnswer || _answerCorrect) return;
    _showingAnswer = false;
    notifyListeners();
  }

  Future<void> answerItem(bool correct) async {
    if (activeItems.isEmpty) return;

    _skipPending = false;
    final current = activeItems.removeAt(0);
    _undoList.add(current);

    if (!correct) {
      activeItems.insert(
        min(
          sharedPreferencesService.getFlashcardDistance() - 1,
          activeItems.length,
        ),
        current,
      );
    }
    notifyListeners();

    if (_undoList.length > 10) {
      _undoList.removeFirst();
    }

    if (activeItems.isEmpty) {
      final response = await dialogService.showCustomDialog(
        variant: DialogType.confirmation,
        title: 'Finished!',
        description: finishedDescription,
        mainButtonTitle: 'Restart',
        secondaryButtonTitle: 'Exit',
        barrierDismissible: false,
      );

      if (response != null && response.confirmed) {
        startSession();
      } else {
        navigationService.back();
      }
    }
  }

  void undo() {
    if (_undoList.isEmpty) return;

    _skipPending = false;
    final current = _undoList.removeLast();
    activeItems.remove(current);
    activeItems.insert(0, current);

    notifyListeners();
  }
}
