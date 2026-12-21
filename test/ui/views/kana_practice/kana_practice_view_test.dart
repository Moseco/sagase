import 'package:flip_card/flip_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/app/app.dialogs.dart';
import 'package:sagase/datamodels/kana.dart';
import 'package:sagase/ui/views/kana_practice/kana_practice_view.dart';
import 'package:sagase/ui/widgets/typing_answer_bar.dart';
import 'package:sagase/utils/constants.dart' as constants;
import 'package:stacked_services/stacked_services.dart';

import '../../../helpers/mocks.dart';

void main() {
  group('KanaPracticeViewTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    final allKana = {
      for (final kana in Kana.getKana(
        scripts: KanaScript.values.toSet(),
        types: KanaType.values.toSet(),
      ))
        kana.kana: kana,
    };

    Kana currentKana(WidgetTester tester) {
      return allKana[tester
          .widgetList<Text>(find.byType(Text))
          .map((e) => e.data)
          .firstWhere(allKana.containsKey)]!;
    }

    bool isShowingFront(WidgetTester tester) {
      return tester
              .state<FlipCardState>(find.byType(FlipCard))
              .controller
              .value ==
          0;
    }

    bool isUndoEnabled(WidgetTester tester) {
      return tester
              .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
              .onPressed !=
          null;
    }

    void stubSelectionDialog(
      MockDialogService dialogService,
      Set<KanaScript> scripts,
      Set<KanaType> types,
    ) {
      when(dialogService.showCustomDialog(
        variant: DialogType.kanaPracticeSelection,
        data: anyNamed('data'),
        barrierDismissible: true,
      )).thenAnswer((_) async => DialogResponse(data: (scripts, types)));
    }

    testWidgets('Progress bar', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();

      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);

      // Wrong answers go back into the deck
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();

      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);
    });

    testWidgets('Typing', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
        getKanaPracticeTypingEnabled: true,
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOne);
      expect(find.byIcon(Icons.undo), findsNothing);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      // Wrong answer should stay on the flashcard and keep the answer
      await tester.enterText(find.byType(TextField), 'ka');
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_forward), findsOne);
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.text('ka'), findsOne);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check), findsOne);
      expect(find.byIcon(Icons.arrow_forward), findsNothing);
      expect(find.text('ka'), findsNothing);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      // Correct answer for the current flashcard
      const romaji = {'ぱ': 'pa', 'ぴ': 'pi', 'ぷ': 'pu', 'ぺ': 'pe', 'ぽ': 'po'};
      final kana = tester
          .widgetList<Text>(find.byType(Text))
          .map((e) => e.data)
          .firstWhere(romaji.containsKey);
      await tester.enterText(find.byType(TextField), romaji[kana]!);
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check), findsOne);
      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);
    });

    testWidgets('Toggle typing', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(Icons.undo), findsOne);

      await tester.tap(find.byIcon(Icons.keyboard));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOne);
      expect(find.byIcon(Icons.undo), findsNothing);

      await tester.tap(find.byIcon(Icons.style));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(Icons.undo), findsOne);
    });

    testWidgets('Flip and undo', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      final firstKana = currentKana(tester);
      expect(isShowingFront(tester), true);
      expect(isUndoEnabled(tester), false);

      await tester.tap(find.byType(FlipCard));
      await tester.pumpAndSettle();

      expect(isShowingFront(tester), false);

      // Answering shows the front of the next flashcard
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();

      expect(isShowingFront(tester), true);
      expect(isUndoEnabled(tester), true);
      expect(currentKana(tester), isNot(firstKana));

      // Undo from the back of a flashcard shows the front of the previous one
      await tester.tap(find.byType(FlipCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();

      expect(isShowingFront(tester), true);
      expect(isUndoEnabled(tester), false);
      expect(currentKana(tester), firstKana);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);
    });

    testWidgets('Swipe flashcards', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      // Short swipe returns the flashcard without answering
      var kana = currentKana(tester);
      await tester.drag(find.byType(FlipCard), const Offset(40, 0));
      await tester.pumpAndSettle();

      expect(currentKana(tester), kana);
      expect(isUndoEnabled(tester), false);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      // Swipe right is correct
      await tester.drag(find.byType(FlipCard), const Offset(300, 0));
      await tester.pumpAndSettle();

      expect(currentKana(tester), isNot(kana));
      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);

      // Swipe left is wrong
      kana = currentKana(tester);
      await tester.drag(find.byType(FlipCard), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(currentKana(tester), isNot(kana));
      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);

      // Undo both swipes
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();
      expect(currentKana(tester), kana);
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);
    });

    testWidgets('Input ignored while swiping', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      // Second answer during the swipe animation is ignored
      final kana = currentKana(tester);
      await tester.tap(find.byIcon(Icons.check));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(currentKana(tester), isNot(kana));
      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);

      // Undo during the swipe animation is ignored
      await tester.tap(find.byIcon(Icons.check));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();

      expect(find.text('2 completed'), findsOne);
      expect(find.text('3 cards left'), findsOne);

      // Undo works once the swipe animation is finished
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();

      expect(currentKana(tester), kana);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);
    });

    testWidgets('Finish and exit', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );
      final navigationService = getAndRegisterNavigationService();

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.check));
        await tester.pumpAndSettle();
      }

      verify(navigationService.back()).called(1);
      expect(find.text('5 completed'), findsOne);
      expect(find.text('0 cards left'), findsOne);
    });

    testWidgets('Finish and restart', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );
      final navigationService = getAndRegisterNavigationService();
      getAndRegisterDialogService(dialogResponseConfirmed: true);

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.check));
        await tester.pumpAndSettle();
      }

      verifyNever(navigationService.back());
      expect(isUndoEnabled(tester), false);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);
    });

    testWidgets('Edit selection', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
      );
      stubSelectionDialog(
        getAndRegisterDialogService(),
        {KanaScript.katakana},
        {KanaType.voiced, KanaType.semiVoiced},
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FlipCard));
      await tester.pumpAndSettle();
      expect(isShowingFront(tester), false);

      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();

      // New session starts on the front of a flashcard
      expect(isShowingFront(tester), true);
      expect(isUndoEnabled(tester), false);
      expect(currentKana(tester).script, KanaScript.katakana);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('25 cards left'), findsOne);
    });

    testWidgets('Edit selection while typing', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
        getKanaPracticeTypingEnabled: true,
      );
      stubSelectionDialog(
        getAndRegisterDialogService(),
        {KanaScript.katakana},
        {KanaType.voiced, KanaType.semiVoiced},
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'ka');
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_forward), findsOne);

      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();

      // Previous answer should be cleared for the new session
      expect(find.byIcon(Icons.check), findsOne);
      expect(find.byIcon(Icons.arrow_forward), findsNothing);
      expect(find.text('ka'), findsNothing);
      expect(currentKana(tester).script, KanaScript.katakana);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('25 cards left'), findsOne);
    });

    testWidgets('Typing submit with keyboard', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
        getKanaPracticeTypingEnabled: true,
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      bool isAnswerVisible(Kana kana) {
        return tester
            .widget<Visibility>(find.ancestor(
              of: find.text(kana.romaji),
              matching: find.byType(Visibility),
            ))
            .visible;
      }

      // Wrong answer shows the correct answer
      final kana = currentKana(tester);
      expect(isAnswerVisible(kana), false);
      await tester.enterText(find.byType(TextField), 'ka');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(isAnswerVisible(kana), true);
      expect(find.text('ka'), findsOne);
      expect(find.byIcon(Icons.arrow_forward), findsOne);

      // Submitting again moves on to the next flashcard
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(currentKana(tester), isNot(kana));
      expect(find.text('ka'), findsNothing);
      expect(find.byIcon(Icons.check), findsOne);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      // Correct answer
      await tester.enterText(
        find.byType(TextField),
        currentKana(tester).romaji,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);
    });

    testWidgets('Typing disabled while showing answer', (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
        getKanaPracticeTypingEnabled: true,
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      String fieldText() =>
          tester.widget<TextField>(find.byType(TextField)).controller!.text;

      final kana = currentKana(tester);
      await tester.enterText(find.byType(TextField), 'ka');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_forward), findsOne);

      await tester.enterText(find.byType(TextField), kana.romaji);
      await tester.pumpAndSettle();
      expect(fieldText(), 'ka');
      expect(find.byIcon(Icons.arrow_forward), findsOne);
      await tester.enterText(find.byType(TextField), 'kaa');
      await tester.pumpAndSettle();
      expect(fieldText(), 'ka');
      expect(find.byIcon(Icons.arrow_forward), findsOne);

      // Keyboard should stay connected so submitting still moves on
      expect(tester.testTextInput.hasAnyClients, true);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(currentKana(tester), isNot(kana));
      expect(find.byIcon(Icons.check), findsOne);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      // Typing works again for the next flashcard
      await tester.enterText(find.byType(TextField), 'p');
      await tester.pump();
      expect(fieldText(), 'p');
    });

    testWidgets('Deleting a wrong answer retries the flashcard',
        (tester) async {
      getAndRegisterSharedPreferencesService(
        getKanaPracticeTypes: {KanaType.semiVoiced},
        getKanaPracticeTypingEnabled: true,
      );

      await tester.pumpWidget(
        const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      final kana = currentKana(tester);
      await tester.enterText(find.byType(TextField), 'ka');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_forward), findsOne);

      await tester.enterText(find.byType(TextField), 'k');
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(find.byIcon(Icons.check), findsOne);
      expect(find.byIcon(Icons.arrow_forward), findsNothing);
      expect(currentKana(tester), kana);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('5 cards left'), findsOne);

      await tester.enterText(find.byType(TextField), kana.romaji);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('1 completed'), findsOne);
      expect(find.text('4 cards left'), findsOne);
    });

    group('Rapid mode', () {
      const delay = Duration(milliseconds: constants.defaultRapidModeDelay);
      const tick = Duration(milliseconds: 1);

      void registerPreferences({
        bool rapidModeEnabled = true,
        int rapidModeDelay = constants.defaultRapidModeDelay,
      }) {
        getAndRegisterSharedPreferencesService(
          getKanaPracticeTypes: {KanaType.semiVoiced},
          getKanaPracticeTypingEnabled: true,
          getRapidModeEnabled: rapidModeEnabled,
          getRapidModeDelay: rapidModeDelay,
        );
      }

      String fieldText(WidgetTester tester) =>
          tester.widget<TextField>(find.byType(TextField)).controller!.text;

      testWidgets('Correct answer is submitted and moves on', (tester) async {
        registerPreferences();
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        final kana = currentKana(tester);
        await tester.enterText(find.byType(TextField), 'p');
        await tester.pump();
        await tester.pump(delay * 2);
        expect(find.byIcon(Icons.check), findsOne);
        expect(fieldText(tester), 'p');

        await tester.enterText(find.byType(TextField), kana.romaji);
        await tester.pump();
        expect(find.byIcon(Icons.arrow_forward), findsOne);
        expect(currentKana(tester), kana);
        expect(find.text('0 completed'), findsOne);
        final answer = find.ancestor(
          of: find.text(kana.romaji),
          matching: find.byType(Visibility),
        );
        expect(tester.widget<Visibility>(answer).visible, true);
        expect(
          tester
              .widget<Text>(find.descendant(
                of: answer,
                matching: find.byType(Text),
              ))
              .style
              ?.color,
          Colors.green,
        );

        await tester.pump(delay - tick);
        expect(find.text('0 completed'), findsOne);

        await tester.pump(tick);
        await tester.pump();
        expect(currentKana(tester), isNot(kana));
        expect(fieldText(tester), '');
        expect(find.byIcon(Icons.check), findsOne);
        expect(find.text('1 completed'), findsOne);
        expect(find.text('4 cards left'), findsOne);
      });

      testWidgets('Custom delay', (tester) async {
        registerPreferences(rapidModeDelay: 1000);
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          currentKana(tester).romaji,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 999));
        expect(find.byIcon(Icons.arrow_forward), findsOne);
        expect(find.text('0 completed'), findsOne);

        await tester.pump(tick);
        await tester.pump();
        expect(find.byIcon(Icons.check), findsOne);
        expect(find.text('1 completed'), findsOne);
      });

      testWidgets('No delay moves on without showing the answer',
          (tester) async {
        registerPreferences(rapidModeDelay: 0);
        final dialogService = getAndRegisterDialogService();
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'ka');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.arrow_forward), findsOne);
        expect(fieldText(tester), 'ka');
        await tester.enterText(find.byType(TextField), 'k');
        await tester.pump();

        for (int i = 0; i < 5; i++) {
          expect(find.text('$i completed'), findsOne);
          await tester.enterText(
            find.byType(TextField),
            currentKana(tester).romaji,
          );
          await tester.pump();
          expect(find.byIcon(Icons.arrow_forward), findsNothing);
          expect(fieldText(tester), '');
        }

        await tester.pumpAndSettle();
        verify(dialogService.showCustomDialog(
          variant: DialogType.confirmation,
          title: 'Finished!',
          description: anyNamed('description'),
          mainButtonTitle: anyNamed('mainButtonTitle'),
          secondaryButtonTitle: anyNamed('secondaryButtonTitle'),
          barrierDismissible: anyNamed('barrierDismissible'),
        )).called(1);
      });

      testWidgets('Wrong answer waits for the user', (tester) async {
        registerPreferences();
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        final kana = currentKana(tester);
        await tester.enterText(find.byType(TextField), 'ka');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await tester.pump(delay * 2);
        expect(find.byIcon(Icons.arrow_forward), findsOne);
        expect(fieldText(tester), 'ka');
        expect(currentKana(tester), kana);

        await tester.enterText(find.byType(TextField), 'k');
        await tester.pump();
        expect(fieldText(tester), '');
        await tester.enterText(find.byType(TextField), kana.romaji);
        await tester.pump();
        await tester.pump(delay);
        await tester.pump();
        expect(find.text('1 completed'), findsOne);
      });

      testWidgets('Submitting moves on without waiting', (tester) async {
        registerPreferences();
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          currentKana(tester).romaji,
        );
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(find.text('1 completed'), findsOne);

        // The next flashcard is not affected by the canceled timer
        await tester.pump(delay * 2);
        expect(find.text('1 completed'), findsOne);
        expect(find.text(TypingAnswerBar.skipHintText), findsNothing);
      });

      testWidgets('Submitting right before the timer ends', (tester) async {
        registerPreferences();
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        final kana = currentKana(tester);
        await tester.enterText(find.byType(TextField), kana.romaji);
        await tester.pump();
        await tester.pump(delay - tick);

        // The timer ends before the next frame would cancel it
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump(tick * 2);
        expect(currentKana(tester), isNot(kana));
        expect(find.text('1 completed'), findsOne);
        expect(find.text(TypingAnswerBar.skipHintText), findsNothing);
      });

      testWidgets('Open dialog pauses moving on', (tester) async {
        registerPreferences();
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          currentKana(tester).romaji,
        );
        await tester.pump();
        final context = tester.element(find.byType(KanaPracticeView));
        showDialog(context: context, builder: (_) => const Text('Dialog'));
        await tester.pump();
        await tester.pump(delay * 2);
        expect(find.text('Dialog'), findsOne);
        expect(find.text('0 completed'), findsOne);

        Navigator.of(context).pop();
        await tester.pump();
        await tester.pump(delay);
        await tester.pump();
        expect(find.text('1 completed'), findsOne);
      });

      testWidgets('Leaving does not finish the session', (tester) async {
        registerPreferences();
        final dialogService = getAndRegisterDialogService();
        await tester.pumpWidget(const MaterialApp(home: Text('Home')));
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.push(MaterialPageRoute(
          builder: (_) => const KanaPracticeView(randomSeed: 123),
        ));
        await tester.pumpAndSettle();

        for (int i = 0; i < 5; i++) {
          if (i != 0) {
            await tester.pump(delay);
            await tester.pump();
          }
          expect(find.text('$i completed'), findsOne);
          await tester.enterText(
            find.byType(TextField),
            currentKana(tester).romaji,
          );
          await tester.pump();
        }

        // Leave right before the last flashcard would be completed so that the
        // timer ends during the transition
        await tester.pump(delay - tick);
        navigator.pop();
        await tester.pump();
        await tester.pump(tick * 2);
        expect(find.byType(KanaPracticeView), findsOne);
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOne);
        verifyNever(dialogService.showCustomDialog(
          variant: anyNamed('variant'),
          title: anyNamed('title'),
          description: anyNamed('description'),
          mainButtonTitle: anyNamed('mainButtonTitle'),
          secondaryButtonTitle: anyNamed('secondaryButtonTitle'),
          barrierDismissible: anyNamed('barrierDismissible'),
        ));
      });

      testWidgets('Disabled', (tester) async {
        registerPreferences(rapidModeEnabled: false);
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        final kana = currentKana(tester);
        await tester.enterText(find.byType(TextField), kana.romaji);
        await tester.pump();
        await tester.pump(delay * 2);
        expect(find.byIcon(Icons.check), findsOne);
        expect(fieldText(tester), kana.romaji);
        expect(find.text('0 completed'), findsOne);
      });

      testWidgets('Toggle button', (tester) async {
        final sharedPreferencesService = getAndRegisterSharedPreferencesService(
          getKanaPracticeTypes: {KanaType.semiVoiced},
        );
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.flash_off), findsNothing);
        expect(find.byIcon(Icons.flash_on), findsNothing);
        await tester.tap(find.byIcon(Icons.keyboard));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.flash_off), findsOne);

        await tester.tap(find.byIcon(Icons.flash_off));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.flash_on), findsOne);
        verify(sharedPreferencesService.setRapidModeEnabled(true)).called(1);

        await tester.enterText(
          find.byType(TextField),
          currentKana(tester).romaji,
        );
        await tester.pump();
        await tester.pump(delay);
        await tester.pump();
        expect(find.text('1 completed'), findsOne);

        await tester.enterText(
          find.byType(TextField),
          currentKana(tester).romaji,
        );
        await tester.pump();
        await tester.tap(find.byIcon(Icons.flash_on));
        await tester.pump();
        await tester.pump(delay * 2);
        expect(find.byIcon(Icons.flash_off), findsOne);
        expect(find.byIcon(Icons.arrow_forward), findsOne);
        expect(find.text('1 completed'), findsOne);
        verify(sharedPreferencesService.setRapidModeEnabled(false)).called(1);

        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pump();
        expect(find.text('2 completed'), findsOne);

        await tester.tap(find.byIcon(Icons.style));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.flash_off), findsNothing);
      });

      testWidgets('Long press toggle button to edit delay', (tester) async {
        final sharedPreferencesService = getAndRegisterSharedPreferencesService(
          getKanaPracticeTypes: {KanaType.semiVoiced},
          getKanaPracticeTypingEnabled: true,
          getRapidModeEnabled: true,
        );
        final dialogService = getAndRegisterDialogService();
        when(dialogService.showCustomDialog(
          variant: DialogType.rapidModeDelay,
          barrierDismissible: true,
        )).thenAnswer((_) async {
          when(sharedPreferencesService.getRapidModeDelay()).thenReturn(1000);
          return null;
        });
        await tester.pumpWidget(
          const MaterialApp(home: KanaPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        await tester.longPress(find.byIcon(Icons.flash_on));
        await tester.pumpAndSettle();
        verify(dialogService.showCustomDialog(
          variant: DialogType.rapidModeDelay,
          barrierDismissible: true,
        )).called(1);
        expect(find.byIcon(Icons.flash_on), findsOne);
        verifyNever(
          sharedPreferencesService.setRapidModeEnabled(any),
        );

        await tester.enterText(
          find.byType(TextField),
          currentKana(tester).romaji,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 999));
        expect(find.text('0 completed'), findsOne);
        await tester.pump(tick);
        await tester.pump();
        expect(find.text('1 completed'), findsOne);
      });
    });
  });
}
