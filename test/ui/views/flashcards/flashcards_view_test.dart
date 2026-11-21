import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sagase/ui/views/flashcards/flashcards_view.dart';
import 'package:sagase/ui/views/flashcards/flashcards_viewmodel.dart';
import 'package:sagase/ui/views/flashcards/widgets/flashcard_vocab.dart';
import 'package:sagase/ui/widgets/pitch_accent_text.dart';
import 'package:sagase/utils/date_time_utils.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../../../helpers/common/flashcard_set_data.dart';
import '../../../helpers/common/kanji_data.dart';
import '../../../helpers/common/vocab_data.dart';
import '../../../helpers/mocks.dart';

void main() {
  group('FlashcardsViewTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    group('Progress bar', () {
      group('Normal mode', () {
        testWidgets('New cards', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 0,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 0,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due tomorrow
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.normal,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('0 new cards completed'), findsOne);
          expect(find.text('2 new cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 new cards completed'), findsOne);
          expect(find.text('1 new cards left'), findsOne);
        });

        testWidgets('New cards and completed', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 1,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 2,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due tomorrow
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('2 new cards completed'), findsOne);
          expect(find.text('2 new cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('3 new cards completed'), findsOne);
          expect(find.text('1 new cards left'), findsOne);
        });

        testWidgets('Due cards', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 0,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 0,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('0 completed'), findsOne);
          expect(find.text('2 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 completed'), findsOne);
          expect(find.text('1 due cards left'), findsOne);
        });

        testWidgets('Due cards and completed', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 1,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 2,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('3 completed'), findsOne);
          expect(find.text('2 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('4 completed'), findsOne);
          expect(find.text('1 due cards left'), findsOne);
        });

        testWidgets('Finish due cards', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 0,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 0,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('0 completed'), findsOne);
          expect(find.text('2 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 completed'), findsOne);
          expect(find.text('1 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('0 new cards completed'), findsOne);
          expect(find.text('2 new cards left'), findsOne);
        });

        testWidgets('Finish due cards with completed', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 1,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 2,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('3 completed'), findsOne);
          expect(find.text('2 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('4 completed'), findsOne);
          expect(find.text('1 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('2 new cards completed'), findsOne);
          expect(find.text('2 new cards left'), findsOne);
        });
      });

      group('Learning mode', () {
        testWidgets('New cards', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 0,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 0,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due tomorrow
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('0 new cards completed'), findsOne);
          expect(find.text('2 new cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 new cards completed'), findsOne);
          expect(find.text('1 new cards left'), findsOne);
        });

        testWidgets('New cards and completed', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 1,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 2,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due tomorrow
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('2 new cards completed'), findsOne);
          expect(find.text('2 new cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('3 new cards completed'), findsOne);
          expect(find.text('1 new cards left'), findsOne);
        });

        testWidgets('Due cards', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 0,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 0,
            ),
            getFlashcardSetFlashcards: [
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('0 completed'), findsOne);
          expect(find.text('2 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 completed'), findsOne);
          expect(find.text('1 due cards left'), findsOne);
        });

        testWidgets('Due cards only and completed', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 1,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 2,
            ),
            getFlashcardSetFlashcards: [
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('3 completed'), findsOne);
          expect(find.text('2 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('4 completed'), findsOne);
          expect(find.text('1 due cards left'), findsOne);
        });

        testWidgets('Due and new cards', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 0,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 0,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
                randomSeed: 123,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('0 (0) completed'), findsOne);
          expect(find.text('2 (2) due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('0 (1) completed'), findsOne);
          expect(find.text('2 (1) due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('0 (2) completed'), findsOne);
          expect(find.text('2 (0) due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 (2) completed'), findsOne);
          expect(find.text('1 (0) due cards left'), findsOne);
        });

        testWidgets('Due and new cards and completed', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 1,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 2,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
                randomSeed: 123,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('1 (2) completed'), findsOne);
          expect(find.text('2 (2) due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 (3) completed'), findsOne);
          expect(find.text('2 (1) due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 (4) completed'), findsOne);
          expect(find.text('2 (0) due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('2 (4) completed'), findsOne);
          expect(find.text('1 (0) due cards left'), findsOne);
        });

        testWidgets('Due card with no new cards added', (tester) async {
          getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 3,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 10,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('13 completed'), findsOne);
          expect(find.text('1 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('10 new cards completed'), findsOne);
          expect(find.text('1 new cards left'), findsOne);
        });

        testWidgets('Due and new cards and details disabled', (tester) async {
          getAndRegisterDictionaryService(
            getRecentFlashcardSetReport: FlashcardSetReport(
              id: 0,
              flashcardSetId: 0,
              date: DateTime.now().toInt(),
              dueFlashcardsCompleted: 0,
              dueFlashcardsGotWrong: 0,
              newFlashcardsCompleted: 0,
            ),
            getFlashcardSetFlashcards: [
              // New
              getVocabYes(),
              // Started
              getVocabMaybe()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabMaybe(),
                  frontType: FrontType.japanese,
                ),
              // Due today
              getVocabNo1()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo1(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due today
              getVocabNo2()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo2(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().toInt(),
                ),
              // Due tomorrow
              getVocabNo3()
                ..spacedRepetitionData = SpacedRepetitionData.initial(
                  dictionaryItem: getVocabNo3(),
                  frontType: FrontType.japanese,
                ).copyWith(
                  interval: 1,
                  totalAnswers: 1,
                  totalWrongAnswers: 0,
                  dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
                ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp(
              home: FlashcardsView(
                createDefaultFlashcardSet(),
                startMode: FlashcardStartMode.learning,
                randomSeed: 123,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('0 completed'), findsOne);
          expect(find.text('4 due cards left'), findsOne);

          await tester.tap(find.byIcon(Icons.done_all));
          await tester.pumpAndSettle();

          expect(find.text('1 completed'), findsOne);
          expect(find.text('3 due cards left'), findsOne);
        });
      });

      testWidgets('Progress bar skip mode', (tester) async {
        getAndRegisterSharedPreferencesService(getShowDetailedProgress: true);
        getAndRegisterDictionaryService(
          getRecentFlashcardSetReport: FlashcardSetReport(
            id: 0,
            flashcardSetId: 0,
            date: DateTime.now().toInt(),
            dueFlashcardsCompleted: 0,
            dueFlashcardsGotWrong: 0,
            newFlashcardsCompleted: 0,
          ),
          getFlashcardSetFlashcards: [
            // New
            getVocabYes(),
            // Started
            getVocabMaybe()
              ..spacedRepetitionData = SpacedRepetitionData.initial(
                dictionaryItem: getVocabMaybe(),
                frontType: FrontType.japanese,
              ),
            // Due today
            getVocabNo1()
              ..spacedRepetitionData = SpacedRepetitionData.initial(
                dictionaryItem: getVocabNo1(),
                frontType: FrontType.japanese,
              ).copyWith(
                interval: 1,
                totalAnswers: 1,
                totalWrongAnswers: 0,
                dueDate: DateTime.now().toInt(),
              ),
            // Due tomorrow
            getVocabNo3()
              ..spacedRepetitionData = SpacedRepetitionData.initial(
                dictionaryItem: getVocabNo3(),
                frontType: FrontType.japanese,
              ).copyWith(
                interval: 1,
                totalAnswers: 1,
                totalWrongAnswers: 0,
                dueDate: DateTime.now().add(const Duration(days: 1)).toInt(),
              ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: FlashcardsView(
              createDefaultFlashcardSet(),
              startMode: FlashcardStartMode.skip,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0 new cards completed'), findsOne);
        expect(find.text('2 new cards left'), findsOne);

        await tester.tap(find.byIcon(Icons.done_all));
        await tester.pumpAndSettle();

        expect(find.text('1 new cards completed'), findsOne);
        expect(find.text('1 new cards left'), findsOne);
      });

      testWidgets('Progress bar random order', (tester) async {
        getAndRegisterSharedPreferencesService();
        getAndRegisterDictionaryService(
          getFlashcardSetFlashcards: [
            getVocabYes(),
            getVocabMaybe(),
            getVocabNo1(),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: FlashcardsView(
              createDefaultFlashcardSet()..usingSpacedRepetition = false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0 completed'), findsOne);
        expect(find.text('3 cards left'), findsOne);

        await tester.tap(find.byIcon(Icons.check));
        await tester.pumpAndSettle();

        expect(find.text('1 completed'), findsOne);
        expect(find.text('2 cards left'), findsOne);

        // Wrong answers go back into the deck
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        expect(find.text('1 completed'), findsOne);
        expect(find.text('2 cards left'), findsOne);
      });
    });

    testWidgets('Input ignored while swiping', (tester) async {
      getAndRegisterSharedPreferencesService();
      getAndRegisterDictionaryService(
        getRecentFlashcardSetReport: FlashcardSetReport(
          id: 0,
          flashcardSetId: 0,
          date: DateTime.now().toInt(),
          dueFlashcardsCompleted: 0,
          dueFlashcardsGotWrong: 0,
          newFlashcardsCompleted: 0,
        ),
        getFlashcardSetFlashcards: [
          getVocabYes(),
          getVocabMaybe(),
          getVocabNo1(),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: FlashcardsView(
            createDefaultFlashcardSet(),
            startMode: FlashcardStartMode.normal,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 new cards completed'), findsOne);
      expect(find.text('3 new cards left'), findsOne);

      // Second answer during the swipe animation is ignored
      await tester.tap(find.byIcon(Icons.done_all));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.text('1 new cards completed'), findsOne);
      expect(find.text('2 new cards left'), findsOne);

      // Undo during the swipe animation is ignored
      await tester.tap(find.byIcon(Icons.done_all));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();

      expect(find.text('2 new cards completed'), findsOne);
      expect(find.text('1 new cards left'), findsOne);
    });

    // Shows the flashcards view with a single vocab flashcard
    Future<void> pumpVocabFlashcard(
      WidgetTester tester,
      FlashcardSet flashcardSet,
      Vocab vocab,
    ) async {
      getAndRegisterSharedPreferencesService();
      getAndRegisterDictionaryService(
        getRecentFlashcardSetReport: FlashcardSetReport(
          id: 0,
          flashcardSetId: 0,
          date: DateTime.now().toInt(),
          dueFlashcardsCompleted: 0,
          dueFlashcardsGotWrong: 0,
          newFlashcardsCompleted: 0,
        ),
        getFlashcardSetFlashcards: [vocab],
        getKanji: getKanji1(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: FlashcardsView(
            flashcardSet,
            startMode: FlashcardStartMode.normal,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    group('Flashcard front', () {
      // TODO
      Finder findOnFront(String text) {
        return find.descendant(
          of: find.byType(VocabFlashcardFront),
          matching: find.text(text),
        );
      }

      testWidgets('Vocab with first reading that belongs to another writing',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet()..vocabShowReading = true,
          getVocabReadingForOtherWriting(),
        );

        // Reading shown is the one that belongs to the writing
        expect(findOnFront('泣き面'), findsOne);
        expect(findOnFront('なきつら'), findsOne);
        expect(findOnFront('なきっつら'), findsNothing);
      });

      testWidgets('Vocab with first reading without kanji', (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet()..vocabShowReading = true,
          getVocabReadingWithoutKanji(),
        );

        expect(findOnFront('菖蒲'), findsOne);
        expect(findOnFront('あやめ'), findsOne);
        expect(findOnFront('アヤメ'), findsNothing);
      });

      testWidgets('Usually kana vocab with first reading without kanji',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet(),
          getVocabUsuallyKanaReadingWithoutKanji(),
        );

        // Shown in kana so the first reading is used
        expect(findOnFront('儒艮'), findsOne);
        expect(findOnFront('ジュゴン'), findsOne);
        expect(findOnFront('じゅごん'), findsNothing);
      });

      testWidgets('Vocab with only search-only writing', (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet(),
          getVocabSearchOnlyWriting(),
        );

        expect(findOnFront('いらっしゃる'), findsOne);
        expect(find.text('居らっしゃる'), findsNothing);
      });
    });

    group('Flashcard back', () {
      // TODO
      Finder findOnBack(Finder matching) {
        return find.descendant(
          of: find.byType(VocabFlashcardBack),
          matching: matching,
        );
      }

      testWidgets('Vocab with first reading that belongs to another writing',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet(),
          getVocabReadingForOtherWriting(),
        );

        // Reading shown is the one that belongs to the writing
        expect(findOnBack(find.text('泣き面')), findsOne);
        expect(findOnBack(find.text('なきつら')), findsOne);
        expect(findOnBack(find.text('なきっつら')), findsNothing);
      });

      testWidgets('Pitch accent of the reading that belongs to the writing',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet()..vocabShowPitchAccent = true,
          getVocabReadingForOtherWriting(),
        );

        // First reading has no pitch accent but the shown reading does
        final pitchAccentText = tester.widget<PitchAccentText>(
          findOnBack(find.byType(PitchAccentText)),
        );
        expect(pitchAccentText.text, 'なきつら');
        expect(pitchAccentText.pitchAccents, [0]);
      });

      testWidgets('Usually kana vocab with first reading without kanji',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet(),
          getVocabUsuallyKanaReadingWithoutKanji(),
        );

        // Shown in kana so the first reading is used
        expect(findOnBack(find.text('儒艮')), findsOne);
        expect(findOnBack(find.text('ジュゴン')), findsOne);
        expect(findOnBack(find.text('じゅごん')), findsNothing);
      });

      testWidgets('Alternatives do not include search-only forms',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet()..vocabShowAlternatives = true,
          getVocabUsuallyKanaReadingWithoutKanji(),
        );

        expect(findOnBack(find.text('儒艮')), findsOne);
        expect(findOnBack(find.text('ジュゴン, じゅごん')), findsOne);
      });

      testWidgets('Alternatives start with the reading shown on the front',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet()..vocabShowAlternatives = true,
          getVocabReadingForOtherWriting(),
        );

        expect(findOnBack(find.text('泣き面, 泣きっ面')), findsOne);
        expect(findOnBack(find.text('なきつら, なきっつら')), findsOne);
      });

      testWidgets('Alternatives do not repeat the pitch accent reading',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet()
            ..vocabShowPitchAccent = true
            ..vocabShowAlternatives = true,
          getVocabReadingForOtherWriting(),
        );

        // Shown reading has pitch accent and is followed by the other reading
        final pitchAccentText = tester.widget<PitchAccentText>(
          findOnBack(find.byType(PitchAccentText)),
        );
        expect(pitchAccentText.text, 'なきつら');
        expect(
          findOnBack(find.textContaining('なきっつら')),
          findsOne,
        );
        expect(findOnBack(find.textContaining('なきつら')), findsNothing);
      });

      testWidgets('Single reading is not repeated with pitch accent',
          (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet()
            ..vocabShowPitchAccent = true
            ..vocabShowAlternatives = true,
          getVocabSearchOnlyWriting(),
        );

        final pitchAccentText = tester.widget<PitchAccentText>(
          findOnBack(find.byType(PitchAccentText)),
        );
        expect(pitchAccentText.text, 'いらっしゃる');
        expect(findOnBack(find.textContaining('いらっしゃる')), findsNothing);
      });

      testWidgets('Vocab with only search-only writing', (tester) async {
        await pumpVocabFlashcard(
          tester,
          createDefaultFlashcardSet(),
          getVocabSearchOnlyWriting(),
        );

        expect(findOnBack(find.text('いらっしゃる')), findsOne);
        expect(find.text('居らっしゃる'), findsNothing);
      });
    });
  });
}
