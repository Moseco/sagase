import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/app/app.dialogs.dart';
import 'package:sagase/datamodels/conjugation_practice.dart';
import 'package:sagase/ui/views/conjugation_practice/conjugation_practice_view.dart';
import 'package:sagase/ui/widgets/furigana_text.dart';
import 'package:sagase/ui/widgets/typing_answer_bar.dart';
import 'package:sagase/utils/constants.dart' as constants;
import 'package:stacked_services/stacked_services.dart';

import '../../../helpers/mocks.dart';

void main() {
  group('ConjugationPracticeViewTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    String currentFormTitle(WidgetTester tester) {
      final titles = ConjugationPracticeForm.values.map((e) => e.title).toSet();
      return tester
          .widgetList<Text>(find.byType(Text))
          .map((e) => e.data)
          .firstWhere(titles.contains)!;
    }

    bool isAnswerVisible(WidgetTester tester) {
      return tester.widget<Visibility>(find.byType(Visibility)).visible;
    }

    TextField textField(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField));

    Color? furiganaColor(WidgetTester tester, String furigana) => tester
        .widget<FuriganaText>(find.byWidgetPredicate(
          (widget) => widget is FuriganaText && widget.text == furigana,
        ))
        .style
        ?.color;

    String answerFurigana(String formTitle) =>
        formTitle == 'Past' ? '死[し]んだ' : '死[し]なない';

    testWidgets('Romaji is converted while typing', (tester) async {
      getAndRegisterSharedPreferencesService(
        getConjugationPracticeWordTypes: {ConjugationPracticeWordType.godanNu},
        getConjugationPracticeForms: {ConjugationPracticeForm.past},
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'shin');
      await tester.pump();
      expect(find.text('しn'), findsOne);

      await tester.enterText(find.byType(TextField), 'しnd');
      await tester.pump();
      expect(find.text('しんd'), findsOne);
    });

    testWidgets('Answering questions', (tester) async {
      getAndRegisterSharedPreferencesService(
        getConjugationPracticeWordTypes: {ConjugationPracticeWordType.godanNu},
        getConjugationPracticeForms: {
          ConjugationPracticeForm.past,
          ConjugationPracticeForm.negative,
        },
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 completed'), findsOne);
      expect(find.text('2 left'), findsOne);
      expect(find.text('to die'), findsOne);
      expect(isAnswerVisible(tester), false);

      // Wrong answer shows the correct answer and keeps the input
      final firstForm = currentFormTitle(tester);
      await tester.enterText(find.byType(TextField), 'shinu');
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();

      expect(isAnswerVisible(tester), true);
      expect(find.byIcon(Icons.arrow_forward), findsOne);
      expect(find.text('しぬ'), findsOne);
      expect(find.text('Godan ぬ'), findsOne);
      expect(find.text('0 completed'), findsOne);
      expect(furiganaColor(tester, answerFurigana(firstForm)), Colors.red);
      expect(textField(tester).style?.color, Colors.red);

      // Typing is blocked while showing the answer
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(find.text('しぬ'), findsOne);

      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.pumpAndSettle();

      expect(isAnswerVisible(tester), false);
      expect(find.text('しぬ'), findsNothing);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('2 left'), findsOne);

      // Correct answer shows the answer in green and keeps the input
      final secondForm = currentFormTitle(tester);
      expect(secondForm, isNot(firstForm));
      await tester.enterText(
        find.byType(TextField),
        secondForm == 'Past' ? 'shinda' : 'shinanai',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(isAnswerVisible(tester), true);
      expect(find.byIcon(Icons.arrow_forward), findsOne);
      expect(furiganaColor(tester, answerFurigana(secondForm)), Colors.green);
      expect(textField(tester).style?.color, Colors.green);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('2 left'), findsOne);

      // Deleting does not retry a correct answer
      final input = textField(tester).controller!.text;
      await tester.enterText(
        find.byType(TextField),
        input.substring(0, input.length - 1),
      );
      await tester.pumpAndSettle();
      expect(textField(tester).controller!.text, input);
      expect(isAnswerVisible(tester), true);

      // The keyboard action moves on to the next question
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('1 completed'), findsOne);
      expect(find.text('1 left'), findsOne);
      expect(isAnswerVisible(tester), false);
      expect(textField(tester).controller!.text, '');
    });

    testWidgets('Deleting a wrong answer retries the question', (tester) async {
      getAndRegisterSharedPreferencesService(
        getConjugationPracticeWordTypes: {ConjugationPracticeWordType.godanNu},
        getConjugationPracticeForms: {
          ConjugationPracticeForm.past,
          ConjugationPracticeForm.negative,
        },
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      TextEditingController controller() =>
          tester.widget<TextField>(find.byType(TextField)).controller!;

      final form = currentFormTitle(tester);
      await tester.enterText(find.byType(TextField), 'shinan');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Trailing n is converted on submit with the cursor kept at the end
      expect(isAnswerVisible(tester), true);
      expect(controller().text, 'しなん');
      expect(
        controller().selection,
        const TextSelection.collapsed(offset: 3),
      );

      // Deleting a character clears the input and hides the answer
      await tester.enterText(find.byType(TextField), 'しな');
      await tester.pumpAndSettle();

      expect(controller().text, '');
      expect(isAnswerVisible(tester), false);
      expect(find.byIcon(Icons.check), findsOne);
      expect(currentFormTitle(tester), form);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('2 left'), findsOne);

      // The same question can be answered again
      await tester.enterText(
        find.byType(TextField),
        form == 'Past' ? 'shinda' : 'shinanai',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(furiganaColor(tester, answerFurigana(form)), Colors.green);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('1 completed'), findsOne);
      expect(find.text('1 left'), findsOne);
    });

    testWidgets('Empty submit skips after submitting twice', (tester) async {
      getAndRegisterSharedPreferencesService(
        getConjugationPracticeWordTypes: {ConjugationPracticeWordType.godanNu},
        getConjugationPracticeForms: {
          ConjugationPracticeForm.past,
          ConjugationPracticeForm.negative,
        },
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      // Submitting without an answer asks to submit again
      final firstForm = currentFormTitle(tester);
      expect(find.text(TypingAnswerBar.skipHintText), findsNothing);
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(find.text(TypingAnswerBar.skipHintText), findsOne);
      expect(isAnswerVisible(tester), false);
      expect(find.byIcon(Icons.check), findsOne);
      expect(currentFormTitle(tester), firstForm);

      // Submitting without an answer again reveals the answer as wrong
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(TypingAnswerBar.skipHintText), findsNothing);
      expect(isAnswerVisible(tester), true);
      expect(furiganaColor(tester, answerFurigana(firstForm)), Colors.red);
      expect(find.byIcon(Icons.arrow_forward), findsOne);
      expect(find.text('0 completed'), findsOne);
      expect(find.text('2 left'), findsOne);

      // Moving on keeps the skipped question in the deck
      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.pumpAndSettle();
      expect(isAnswerVisible(tester), false);
      expect(currentFormTitle(tester), isNot(firstForm));
      expect(find.text('0 completed'), findsOne);
      expect(find.text('2 left'), findsOne);

      // Answer the other question so the skipped one is back
      await tester.enterText(
        find.byType(TextField),
        firstForm == 'Past' ? 'shinanai' : 'shinda',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(currentFormTitle(tester), firstForm);
      expect(find.text('1 completed'), findsOne);

      // Typing an answer after an empty submit cancels the skip
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(TypingAnswerBar.skipHintText), findsOne);
      await tester.enterText(
        find.byType(TextField),
        firstForm == 'Past' ? 'shinda' : 'shinanai',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(isAnswerVisible(tester), true);
      expect(furiganaColor(tester, answerFurigana(firstForm)), Colors.green);
      expect(find.text(TypingAnswerBar.skipHintText), findsNothing);
    });

    testWidgets('Typing and deleting cancels a pending skip', (tester) async {
      getAndRegisterSharedPreferencesService(
        getConjugationPracticeWordTypes: {ConjugationPracticeWordType.godanNu},
        getConjugationPracticeForms: {
          ConjugationPracticeForm.past,
          ConjugationPracticeForm.negative,
        },
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(TypingAnswerBar.skipHintText), findsOne);

      // Typing something and deleting it requires confirming the skip again
      await tester.enterText(find.byType(TextField), 'shi');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text(TypingAnswerBar.skipHintText), findsNothing);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(TypingAnswerBar.skipHintText), findsOne);
      expect(isAnswerVisible(tester), false);
      expect(find.byIcon(Icons.check), findsOne);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(isAnswerVisible(tester), true);
    });

    testWidgets('Double submit does not skip the next question',
        (tester) async {
      getAndRegisterSharedPreferencesService(
        getConjugationPracticeWordTypes: {ConjugationPracticeWordType.godanNu},
        getConjugationPracticeForms: {
          ConjugationPracticeForm.past,
          ConjugationPracticeForm.negative,
        },
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      final firstForm = currentFormTitle(tester);
      await tester.enterText(
        find.byType(TextField),
        firstForm == 'Past' ? 'shinda' : 'shinanai',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(isAnswerVisible(tester), true);

      // The extra submit only shows the hint for the next question
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(isAnswerVisible(tester), false);
      expect(find.byIcon(Icons.check), findsOne);
      expect(find.text(TypingAnswerBar.skipHintText), findsOne);
      expect(currentFormTitle(tester), isNot(firstForm));
      expect(find.text('1 completed'), findsOne);
      expect(find.text('1 left'), findsOne);
    });

    testWidgets('Trailing n is converted on submit', (tester) async {
      getAndRegisterSharedPreferencesService(
        getConjugationPracticeWordTypes: {ConjugationPracticeWordType.godanNu},
        getConjugationPracticeForms: {
          ConjugationPracticeForm.politeNegative,
          ConjugationPracticeForm.past,
        },
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();

      if (currentFormTitle(tester) != 'Polite negative') {
        await tester.enterText(find.byType(TextField), 'shinda');
        await tester.tap(find.byIcon(Icons.check));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pumpAndSettle();
      }
      expect(currentFormTitle(tester), 'Polite negative');

      await tester.enterText(find.byType(TextField), 'shinimasen');
      await tester.pump();
      expect(find.text('しにませn'), findsOne);

      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(textField(tester).controller!.text, 'しにません');
      expect(furiganaColor(tester, '死[し]にません'), Colors.green);

      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.pumpAndSettle();
      expect(find.text('2 completed'), findsOne);
      expect(find.text('0 left'), findsOne);
    });

    testWidgets('Edit selection', (tester) async {
      final dialogService = getAndRegisterDialogService();
      when(dialogService.showCustomDialog(
        variant: DialogType.conjugationPracticeSelection,
        data: anyNamed('data'),
        barrierDismissible: true,
      )).thenAnswer(
        (_) async => DialogResponse(
          data: (
            {ConjugationPracticeWordType.adjectiveIi},
            {ConjugationPracticeForm.past},
          ),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
      );
      await tester.pumpAndSettle();
      expect(find.text('20 left'), findsOne);

      await tester.enterText(find.byType(TextField), 'abc');
      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();

      expect(find.text('2 left'), findsOne);
      expect(find.text('Past'), findsOne);
      expect(find.text('abc'), findsNothing);
    });

    group('Rapid mode', () {
      const delay = Duration(milliseconds: constants.defaultRapidModeDelay);

      Future<void> pumpView(
        WidgetTester tester, {
        required Set<ConjugationPracticeForm> forms,
        bool rapidModeEnabled = true,
        int rapidModeDelay = constants.defaultRapidModeDelay,
      }) async {
        getAndRegisterSharedPreferencesService(
          getConjugationPracticeWordTypes: {
            ConjugationPracticeWordType.godanNu,
          },
          getConjugationPracticeForms: forms,
          getRapidModeEnabled: rapidModeEnabled,
          getRapidModeDelay: rapidModeDelay,
        );
        await tester.pumpWidget(
          const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('Correct answer is submitted and moves on', (tester) async {
        await pumpView(tester, forms: {
          ConjugationPracticeForm.past,
          ConjugationPracticeForm.negative,
        });

        final form = currentFormTitle(tester);
        final romaji = form == 'Past' ? 'shinda' : 'shinanai';
        await tester.enterText(
          find.byType(TextField),
          romaji.substring(0, romaji.length - 1),
        );
        await tester.pump();
        expect(isAnswerVisible(tester), false);

        await tester.enterText(find.byType(TextField), romaji);
        await tester.pump();
        expect(isAnswerVisible(tester), true);
        expect(furiganaColor(tester, answerFurigana(form)), Colors.green);
        expect(find.text('0 completed'), findsOne);

        await tester.pump(delay);
        await tester.pump();
        expect(isAnswerVisible(tester), false);
        expect(currentFormTitle(tester), isNot(form));
        expect(textField(tester).controller!.text, '');
        expect(find.text('1 completed'), findsOne);
        expect(find.text('1 left'), findsOne);
      });

      testWidgets('No delay moves on without showing the answer',
          (tester) async {
        await pumpView(
          tester,
          forms: {
            ConjugationPracticeForm.past,
            ConjugationPracticeForm.negative,
          },
          rapidModeDelay: 0,
        );

        final form = currentFormTitle(tester);
        await tester.enterText(
          find.byType(TextField),
          form == 'Past' ? 'shinda' : 'shinanai',
        );
        await tester.pump();
        expect(isAnswerVisible(tester), false);
        expect(currentFormTitle(tester), isNot(form));
        expect(textField(tester).controller!.text, '');
        expect(find.text('1 completed'), findsOne);
        expect(find.text('1 left'), findsOne);
      });

      testWidgets('No delay shows the answer when rapid mode is disabled',
          (tester) async {
        await pumpView(
          tester,
          forms: {
            ConjugationPracticeForm.past,
            ConjugationPracticeForm.negative,
          },
          rapidModeEnabled: false,
          rapidModeDelay: 0,
        );

        await tester.enterText(
          find.byType(TextField),
          currentFormTitle(tester) == 'Past' ? 'shinda' : 'shinanai',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(isAnswerVisible(tester), true);
        expect(find.text('0 completed'), findsOne);

        await tester.tap(find.byIcon(Icons.flash_off));
        await tester.pumpAndSettle();
        expect(isAnswerVisible(tester), false);
        expect(find.text('1 completed'), findsOne);
      });

      testWidgets('Trailing n is converted', (tester) async {
        await pumpView(tester, forms: {ConjugationPracticeForm.politeNegative});

        await tester.enterText(find.byType(TextField), 'shinimasen');
        await tester.pump();
        expect(textField(tester).controller!.text, 'しにません');
        expect(furiganaColor(tester, '死[し]にません'), Colors.green);

        await tester.pump(delay);
        await tester.pump();
        expect(find.text('1 completed'), findsOne);
      });

      testWidgets('Disabled', (tester) async {
        await pumpView(
          tester,
          forms: {ConjugationPracticeForm.past},
          rapidModeEnabled: false,
        );

        await tester.enterText(find.byType(TextField), 'shinda');
        await tester.pump();
        await tester.pump(delay * 2);
        expect(isAnswerVisible(tester), false);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await tester.pump(delay * 2);
        expect(isAnswerVisible(tester), true);
        expect(find.text('0 completed'), findsOne);
      });

      testWidgets('Toggle button', (tester) async {
        final sharedPreferencesService = getAndRegisterSharedPreferencesService(
          getConjugationPracticeWordTypes: {
            ConjugationPracticeWordType.godanNu,
          },
          getConjugationPracticeForms: {ConjugationPracticeForm.past},
        );
        await tester.pumpWidget(
          const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'shinda');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await tester.pump(delay * 2);
        expect(isAnswerVisible(tester), true);
        expect(find.text('0 completed'), findsOne);

        await tester.tap(find.byIcon(Icons.flash_off));
        await tester.pump();
        expect(find.byIcon(Icons.flash_on), findsOne);
        verify(sharedPreferencesService.setRapidModeEnabled(true)).called(1);
        await tester.pump(delay);
        await tester.pump();
        expect(find.text('1 completed'), findsOne);

        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.flash_on));
        await tester.pump();
        expect(find.byIcon(Icons.flash_off), findsOne);
        verify(sharedPreferencesService.setRapidModeEnabled(false)).called(1);
      });

      testWidgets('Long press toggle button to edit delay', (tester) async {
        final sharedPreferencesService = getAndRegisterSharedPreferencesService(
          getConjugationPracticeWordTypes: {
            ConjugationPracticeWordType.godanNu,
          },
          getConjugationPracticeForms: {
            ConjugationPracticeForm.past,
            ConjugationPracticeForm.negative,
          },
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
          const MaterialApp(home: ConjugationPracticeView(randomSeed: 123)),
        );
        await tester.pumpAndSettle();

        await tester.longPress(find.byIcon(Icons.flash_off));
        await tester.pumpAndSettle();
        verify(dialogService.showCustomDialog(
          variant: DialogType.rapidModeDelay,
          barrierDismissible: true,
        )).called(1);
        expect(find.byIcon(Icons.flash_off), findsOne);
        verifyNever(
          sharedPreferencesService.setRapidModeEnabled(any),
        );

        await tester.tap(find.byIcon(Icons.flash_off));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField),
          currentFormTitle(tester) == 'Past' ? 'shinda' : 'shinanai',
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 999));
        expect(find.text('0 completed'), findsOne);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump();
        expect(find.text('1 completed'), findsOne);
      });
    });
  });
}
