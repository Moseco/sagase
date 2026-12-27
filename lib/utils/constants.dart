import 'package:sagase/datamodels/conjugation_practice.dart';
import 'package:sagase/datamodels/kana.dart';

const int nestedNavigationKey = 1;

final kanjiRegExp = RegExp(r'(\p{Script=Han})', unicode: true);
final onlyFullWidthRomajiRegExp = RegExp(r'^[\uff01-\uff5e]+$');

const keyOnboardingFinished = 'onboarding_finished';
const keyInitialCorrectInterval = 'initial_correct_interval';
const keyInitialVeryCorrectInterval = 'initial_very_correct_interval';
const keyShowNewInterval = 'show_new_interval';
const keyFlashcardLearningModeEnabled = 'flashcard_learning_mode_enabled';
const keyNewFlashcardsPerDay = 'new_flashcards_per_day';
const keyFlashcardDistance = 'flashcard_distance';
const keyFlashcardCorrectAnswersRequired = 'flashcard_correct_answers_required';
const keyShowPitchAccent = 'show_pitch_accent';
const keyUseJapaneseSerifFont = 'use_japanese_serif_font';
const keyAnalyticsEnabled = 'analytics_enabled';
const keyStartOnLearningView = 'start_on_learning_view';
const keyStrokeDiagramStartExpanded = 'stroke_diagram_start_expanded';
const keyReviewStartTimestamp = 'review_start_timestamp';
const keyReviewStartCount = 'review_start_count';
const keyReviewRequested = 'review_requested';
const keyTutorialFlashcardSetSettings = 'tutorial_flashcard_set_settings';
const keyTutorialFlashcards = 'tutorial_flashcards';
const keyTutorialVocab = 'tutorial_vocab';
const keyShowDetailedProgress = 'show_detailed_progress';
const keyChangelogVersionShown = 'changelog_version_shown';
const keyProperNounsEnabled = 'proper_nouns_enabled';
const keyAddNewFlashcardsInBatches = 'add_new_flashcards_in_batches';
const keyKanaPracticeScripts = 'kana_practice_scripts';
const keyKanaPracticeTypes = 'kana_practice_types';
const keyKanaPracticeTypingEnabled = 'kana_practice_typing_enabled';
const keyConjugationPracticeWordTypes = 'conjugation_practice_word_types';
const keyConjugationPracticeForms = 'conjugation_practice_forms';
const keyRapidModeEnabled = 'rapid_mode_enabled';
const keyRapidModeDelay = 'rapid_mode_delay';
const keyShowKanaPractice = 'show_kana_practice';
const keyShowConjugationPractice = 'show_conjugation_practice';

const defaultInitialCorrectInterval = 1;
const defaultInitialVeryCorrectInterval = 4;
const defaultShowNewInterval = false;
const defaultFlashcardLearningModeEnabled = false;
const defaultNewFlashcardsPerDay = 10;
const defaultFlashcardDistance = 15;
const defaultFlashcardCorrectAnswersRequired = 3;
const defaultShowPitchAccent = false;
const defaultUseJapaneseSerifFont = false;
const defaultAnalyticsEnabled = false;
const defaultStartOnLearningView = false;
const defaultStrokeDiagramStartExpanded = true;
const defaultShowDetailedProgress = false;
const defaultProperNounsEnabled = false;
const defaultAddNewFlashcardsInBatches = false;
const defaultKanaPracticeScripts = {KanaScript.hiragana};
const defaultKanaPracticeTypes = {KanaType.basic};
const defaultKanaPracticeTypingEnabled = false;
const defaultConjugationPracticeWordTypes = {
  ConjugationPracticeWordType.godanU,
  ConjugationPracticeWordType.godanKu,
  ConjugationPracticeWordType.godanGu,
  ConjugationPracticeWordType.godanSu,
  ConjugationPracticeWordType.godanTsu,
  ConjugationPracticeWordType.godanNu,
  ConjugationPracticeWordType.godanBu,
  ConjugationPracticeWordType.godanMu,
  ConjugationPracticeWordType.godanRu,
  ConjugationPracticeWordType.ichidan,
  ConjugationPracticeWordType.suru,
  ConjugationPracticeWordType.irregular,
};
const defaultConjugationPracticeForms = {
  ConjugationPracticeForm.polite,
  ConjugationPracticeForm.negative,
  ConjugationPracticeForm.past,
  ConjugationPracticeForm.teForm,
};
const defaultRapidModeEnabled = false;
const defaultRapidModeDelay = 500;
const defaultShowKanaPractice = true;
const defaultShowConjugationPractice = true;

const searchQueryLimit = 1000;

const rapidModeDelayOptions = [0, 500, 750, 1000, 1500];

const userDataTransferFile = 'user_data_transfer.sagase';
const isarDatabaseFile = 'default.isar';
const isarDatabaseLockFile = 'default.isar.lock';
const ocrImagesDir = 'ocr_images';

const currentChangelogVersion = 6;
