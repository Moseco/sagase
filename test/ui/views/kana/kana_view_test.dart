import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/services/text_to_speech_service.dart';
import 'package:sagase/ui/views/kana/kana_view.dart';

import '../../../helpers/mocks.dart';

void main() {
  group('KanaViewTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    testWidgets('Tapping kana speaks it', (tester) async {
      final textToSpeechService = getAndRegisterTextToSpeechService();

      await tester.pumpWidget(const MaterialApp(home: KanaView()));

      await tester.tap(find.text('か'));
      await tester.pump();
      verify(textToSpeechService.speak('カ')).called(1);

      await tester.tap(find.text('ア'));
      await tester.pump();
      await tester.tap(find.text('キ'));
      await tester.pump();
      verify(textToSpeechService.speak('キ')).called(1);
    });

    testWidgets('Tapping hiragana speaks katakana', (tester) async {
      final textToSpeechService = getAndRegisterTextToSpeechService();

      await tester.pumpWidget(const MaterialApp(home: KanaView()));

      // As hiragana this would be read as the particle and pronounced "e"
      await tester.scrollUntilVisible(find.text('へ'), 100);
      await tester.ensureVisible(find.text('へ'));
      await tester.pump();
      await tester.tap(find.text('へ'));
      await tester.pump();
      verify(textToSpeechService.speak('ヘ')).called(1);
      verifyNever(textToSpeechService.speak('へ'));
    });

    testWidgets('Long pressing kana copies it', (tester) async {
      final textToSpeechService = getAndRegisterTextToSpeechService();
      final snackbarService = getAndRegisterSnackbarService();
      when(snackbarService.isSnackbarOpen).thenReturn(false);

      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(const MaterialApp(home: KanaView()));

      await tester.longPress(find.text('か'));
      await tester.pump();
      expect(copied, ['か']);
      verify(snackbarService.showSnackbar(
        message: 'か copied to clipboard',
        duration: anyNamed('duration'),
      )).called(1);
      verifyNever(textToSpeechService.speak(any));
    });

    testWidgets('Missing Japanese voice shows dialog', (tester) async {
      final textToSpeechService = getAndRegisterTextToSpeechService(
        speak: TextToSpeechResult.noJapaneseVoice,
      );
      final dialogService = getAndRegisterDialogService();

      await tester.pumpWidget(const MaterialApp(home: KanaView()));

      await tester.tap(find.text('あ'));
      await tester.pump();
      verify(textToSpeechService.speak('ア')).called(1);
      verify(dialogService.showCustomDialog(
        variant: anyNamed('variant'),
        title: 'Japanese voice not found',
        description: anyNamed('description'),
        mainButtonTitle: anyNamed('mainButtonTitle'),
        barrierDismissible: anyNamed('barrierDismissible'),
      )).called(1);
    });
  });
}
