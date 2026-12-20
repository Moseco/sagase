import 'package:sagase/datamodels/conjugation_practice.dart';
import 'package:sagase/datamodels/kana.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sagase/utils/constants.dart' as constants;
import 'package:stacked/stacked_annotations.dart';

class SharedPreferencesService implements InitializableDependency {
  late final SharedPreferences _sharedPreferences;

  @override
  Future<void> init() async {
    _sharedPreferences = await SharedPreferences.getInstance();
  }

  bool getOnboardingFinished() {
    return _sharedPreferences.getBool(constants.keyOnboardingFinished) ?? false;
  }

  Future<void> setOnboardingFinished() async {
    await _sharedPreferences.setBool(constants.keyOnboardingFinished, true);
  }

  int getInitialCorrectInterval() {
    return _sharedPreferences.getInt(constants.keyInitialCorrectInterval) ??
        constants.defaultInitialCorrectInterval;
  }

  Future<void> setInitialCorrectInterval(int value) async {
    await _sharedPreferences.setInt(
      constants.keyInitialCorrectInterval,
      value,
    );
  }

  int getInitialVeryCorrectInterval() {
    return _sharedPreferences.getInt(constants.keyInitialVeryCorrectInterval) ??
        constants.defaultInitialVeryCorrectInterval;
  }

  Future<void> setInitialVeryCorrectInterval(int value) async {
    await _sharedPreferences.setInt(
      constants.keyInitialVeryCorrectInterval,
      value,
    );
  }

  bool getShowNewInterval() {
    return _sharedPreferences.getBool(constants.keyShowNewInterval) ??
        constants.defaultShowNewInterval;
  }

  Future<void> setShowNewInterval(bool value) async {
    await _sharedPreferences.setBool(constants.keyShowNewInterval, value);
  }

  bool getFlashcardLearningModeEnabled() {
    return _sharedPreferences
            .getBool(constants.keyFlashcardLearningModeEnabled) ??
        constants.defaultFlashcardLearningModeEnabled;
  }

  Future<void> setFlashcardLearningModeEnabled(bool value) async {
    await _sharedPreferences.setBool(
      constants.keyFlashcardLearningModeEnabled,
      value,
    );
  }

  int getNewFlashcardsPerDay() {
    return _sharedPreferences.getInt(constants.keyNewFlashcardsPerDay) ??
        constants.defaultNewFlashcardsPerDay;
  }

  Future<void> setNewFlashcardsPerDay(int value) async {
    await _sharedPreferences.setInt(
      constants.keyNewFlashcardsPerDay,
      value,
    );
  }

  int getFlashcardDistance() {
    return _sharedPreferences.getInt(constants.keyFlashcardDistance) ??
        constants.defaultFlashcardDistance;
  }

  Future<void> setFlashcardDistance(int value) async {
    await _sharedPreferences.setInt(
      constants.keyFlashcardDistance,
      value,
    );
  }

  int getFlashcardCorrectAnswersRequired() {
    return _sharedPreferences
            .getInt(constants.keyFlashcardCorrectAnswersRequired) ??
        constants.defaultFlashcardCorrectAnswersRequired;
  }

  Future<void> setFlashcardCorrectAnswersRequired(int value) async {
    await _sharedPreferences.setInt(
      constants.keyFlashcardCorrectAnswersRequired,
      value,
    );
  }

  bool getShowPitchAccent() {
    return _sharedPreferences.getBool(constants.keyShowPitchAccent) ??
        constants.defaultShowPitchAccent;
  }

  Future<void> setShowPitchAccent(bool value) async {
    await _sharedPreferences.setBool(constants.keyShowPitchAccent, value);
  }

  bool getUseJapaneseSerifFont() {
    return _sharedPreferences.getBool(constants.keyUseJapaneseSerifFont) ??
        constants.defaultUseJapaneseSerifFont;
  }

  Future<void> setUseJapaneseSerifFont(bool value) async {
    await _sharedPreferences.setBool(constants.keyUseJapaneseSerifFont, value);
  }

  bool getAnalyticsEnabled() {
    return _sharedPreferences.getBool(constants.keyAnalyticsEnabled) ??
        constants.defaultAnalyticsEnabled;
  }

  Future<void> setAnalyticsEnabled(bool value) async {
    await _sharedPreferences.setBool(constants.keyAnalyticsEnabled, value);
  }

  bool getStartOnLearningView() {
    return _sharedPreferences.getBool(constants.keyStartOnLearningView) ??
        constants.defaultStartOnLearningView;
  }

  Future<void> setStartOnLearningView(bool value) async {
    await _sharedPreferences.setBool(constants.keyStartOnLearningView, value);
  }

  bool getStrokeDiagramStartExpanded() {
    return _sharedPreferences
            .getBool(constants.keyStrokeDiagramStartExpanded) ??
        constants.defaultStrokeDiagramStartExpanded;
  }

  Future<void> setStrokeDiagramStartExpanded(bool value) async {
    await _sharedPreferences.setBool(
        constants.keyStrokeDiagramStartExpanded, value);
  }

  bool getReviewRequested() {
    return _sharedPreferences.getBool(constants.keyReviewRequested) ?? false;
  }

  Future<void> setReviewRequested() async {
    await _sharedPreferences.setBool(constants.keyReviewRequested, true);
  }

  DateTime getReviewStartTimestamp() {
    late DateTime dateTime;
    int? millisecondsSinceEpoch =
        _sharedPreferences.getInt(constants.keyReviewStartTimestamp);
    if (millisecondsSinceEpoch == null) {
      dateTime = DateTime.now();
      _sharedPreferences.setInt(
          constants.keyReviewStartTimestamp, dateTime.millisecondsSinceEpoch);
    } else {
      dateTime = DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch);
    }
    return dateTime;
  }

  int getReviewStartCount() {
    return _sharedPreferences.getInt(constants.keyReviewStartCount) ?? 0;
  }

  Future<void> setReviewStartCount(int value) async {
    _sharedPreferences.setInt(constants.keyReviewStartCount, value);
  }

  bool getAndSetTutorialFlashcardSetSettings() {
    bool value =
        _sharedPreferences.getBool(constants.keyTutorialFlashcardSetSettings) ??
            true;
    if (value) {
      _sharedPreferences.setBool(
          constants.keyTutorialFlashcardSetSettings, false);
    }

    return value;
  }

  bool getAndSetTutorialFlashcards() {
    bool value =
        _sharedPreferences.getBool(constants.keyTutorialFlashcards) ?? true;
    if (value) {
      _sharedPreferences.setBool(constants.keyTutorialFlashcards, false);
    }

    return value;
  }

  bool getAndSetTutorialVocab() {
    bool value = _sharedPreferences.getBool(constants.keyTutorialVocab) ?? true;
    if (value) {
      _sharedPreferences.setBool(constants.keyTutorialVocab, false);
    }

    return value;
  }

  bool getShowDetailedProgress() {
    return _sharedPreferences.getBool(constants.keyShowDetailedProgress) ??
        constants.defaultShowDetailedProgress;
  }

  Future<void> setShowDetailedProgress(bool value) async {
    await _sharedPreferences.setBool(constants.keyShowDetailedProgress, value);
  }

  int? getChangelogVersionShown() {
    return _sharedPreferences.getInt(constants.keyChangelogVersionShown);
  }

  Future<void> setChangelogVersionShown() async {
    await _sharedPreferences.setInt(
      constants.keyChangelogVersionShown,
      constants.currentChangelogVersion,
    );
  }

  bool getProperNounsEnabled() {
    return _sharedPreferences.getBool(constants.keyProperNounsEnabled) ??
        constants.defaultProperNounsEnabled;
  }

  Future<void> setProperNounsEnabled(bool value) async {
    await _sharedPreferences.setBool(constants.keyProperNounsEnabled, value);
  }

  bool getAddNewFlashcardsInBatches() {
    return _sharedPreferences.getBool(constants.keyAddNewFlashcardsInBatches) ??
        constants.defaultAddNewFlashcardsInBatches;
  }

  Future<void> setAddNewFlashcardsInBatches(bool value) async {
    await _sharedPreferences.setBool(
        constants.keyAddNewFlashcardsInBatches, value);
  }

  Set<KanaScript> getKanaPracticeScripts() {
    final names =
        _sharedPreferences.getStringList(constants.keyKanaPracticeScripts);
    final scripts = KanaScript.values
        .where((e) => names?.contains(e.name) ?? false)
        .toSet();
    return scripts.isEmpty
        ? {...constants.defaultKanaPracticeScripts}
        : scripts;
  }

  Future<void> setKanaPracticeScripts(Set<KanaScript> value) async {
    await _sharedPreferences.setStringList(
      constants.keyKanaPracticeScripts,
      value.map((e) => e.name).toList(),
    );
  }

  Set<KanaType> getKanaPracticeTypes() {
    final names =
        _sharedPreferences.getStringList(constants.keyKanaPracticeTypes);
    final types =
        KanaType.values.where((e) => names?.contains(e.name) ?? false).toSet();
    return types.isEmpty ? {...constants.defaultKanaPracticeTypes} : types;
  }

  Future<void> setKanaPracticeTypes(Set<KanaType> value) async {
    await _sharedPreferences.setStringList(
      constants.keyKanaPracticeTypes,
      value.map((e) => e.name).toList(),
    );
  }

  bool getKanaPracticeTypingEnabled() {
    return _sharedPreferences.getBool(constants.keyKanaPracticeTypingEnabled) ??
        constants.defaultKanaPracticeTypingEnabled;
  }

  Future<void> setKanaPracticeTypingEnabled(bool value) async {
    await _sharedPreferences.setBool(
      constants.keyKanaPracticeTypingEnabled,
      value,
    );
  }

  Set<ConjugationPracticeWordType> getConjugationPracticeWordTypes() {
    final names = _sharedPreferences
        .getStringList(constants.keyConjugationPracticeWordTypes);
    final types = ConjugationPracticeWordType.values
        .where((e) => names?.contains(e.name) ?? false)
        .toSet();
    return types.isEmpty
        ? {...constants.defaultConjugationPracticeWordTypes}
        : types;
  }

  Future<void> setConjugationPracticeWordTypes(
    Set<ConjugationPracticeWordType> value,
  ) async {
    await _sharedPreferences.setStringList(
      constants.keyConjugationPracticeWordTypes,
      value.map((e) => e.name).toList(),
    );
  }

  Set<ConjugationPracticeForm> getConjugationPracticeForms() {
    final names =
        _sharedPreferences.getStringList(constants.keyConjugationPracticeForms);
    final forms = ConjugationPracticeForm.values
        .where((e) => names?.contains(e.name) ?? false)
        .toSet();
    return forms.isEmpty
        ? {...constants.defaultConjugationPracticeForms}
        : forms;
  }

  Future<void> setConjugationPracticeForms(
    Set<ConjugationPracticeForm> value,
  ) async {
    await _sharedPreferences.setStringList(
      constants.keyConjugationPracticeForms,
      value.map((e) => e.name).toList(),
    );
  }

  bool getRapidModeEnabled() {
    return _sharedPreferences.getBool(constants.keyRapidModeEnabled) ??
        constants.defaultRapidModeEnabled;
  }

  Future<void> setRapidModeEnabled(bool value) async {
    await _sharedPreferences.setBool(constants.keyRapidModeEnabled, value);
  }

  int getRapidModeDelay() {
    return _sharedPreferences.getInt(constants.keyRapidModeDelay) ??
        constants.defaultRapidModeDelay;
  }

  Future<void> setRapidModeDelay(int value) async {
    await _sharedPreferences.setInt(constants.keyRapidModeDelay, value);
  }

  bool getShowKanaPractice() {
    return _sharedPreferences.getBool(constants.keyShowKanaPractice) ??
        constants.defaultShowKanaPractice;
  }

  Future<void> setShowKanaPractice(bool value) async {
    await _sharedPreferences.setBool(constants.keyShowKanaPractice, value);
  }

  bool getShowConjugationPractice() {
    return _sharedPreferences.getBool(constants.keyShowConjugationPractice) ??
        constants.defaultShowConjugationPractice;
  }

  Future<void> setShowConjugationPractice(bool value) async {
    await _sharedPreferences.setBool(
      constants.keyShowConjugationPractice,
      value,
    );
  }
}
