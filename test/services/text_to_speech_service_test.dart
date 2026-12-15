import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/services/text_to_speech_service.dart';

import 'text_to_speech_service_test.mocks.dart';

@GenerateNiceMocks([MockSpec<FlutterTts>()])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TextToSpeechServiceTest', () {
    test('Does not speak without Japanese voice', () async {
      final tts = MockFlutterTts();
      when(tts.setLanguage(any)).thenAnswer((_) async => 0);
      final service = TextToSpeechService(tts: tts);

      expect(await service.speak('あき'), TextToSpeechResult.noJapaneseVoice);
      expect(service.japaneseAvailable, false);
      verifyNever(tts.speak(any));

      when(tts.setLanguage(any)).thenAnswer((_) async => 1);
      expect(await service.speak('あき'), TextToSpeechResult.success);
      verify(tts.speak('あき')).called(1);
    });

    test('Engine error', () async {
      final tts = MockFlutterTts();
      when(tts.setLanguage(any)).thenAnswer((_) async => 1);
      when(tts.speak(any)).thenThrow(Exception('engine'));
      final service = TextToSpeechService(tts: tts);

      expect(await service.speak('あき'), TextToSpeechResult.error);
    });

    test('Calls made during setup share it', () async {
      final tts = MockFlutterTts();
      final language = Completer<dynamic>();
      when(tts.setLanguage(any)).thenAnswer((_) => language.future);
      final service = TextToSpeechService(tts: tts);

      final first = service.speak('あ');
      final second = service.speak('い');
      language.complete(0);

      expect(await first, TextToSpeechResult.cancelled);
      expect(await second, TextToSpeechResult.noJapaneseVoice);
      verify(tts.setLanguage('ja-JP')).called(1);
    });

    test('Stopping during setup cancels speaking', () async {
      final tts = MockFlutterTts();
      final language = Completer<dynamic>();
      when(tts.setLanguage(any)).thenAnswer((_) => language.future);
      final service = TextToSpeechService(tts: tts);

      final result = service.speak('あ');
      await service.stop();
      language.complete(1);

      expect(await result, TextToSpeechResult.cancelled);
      verifyNever(tts.speak(any));

      expect(await service.speak('い'), TextToSpeechResult.success);
      verify(tts.speak('い')).called(1);
    });

    test('Missing voice is not reported after stopping', () async {
      final tts = MockFlutterTts();
      final language = Completer<dynamic>();
      when(tts.setLanguage(any)).thenAnswer((_) => language.future);
      final service = TextToSpeechService(tts: tts);

      final result = service.speak('あ');
      await service.stop();
      language.complete(0);

      expect(await result, TextToSpeechResult.cancelled);
    });

    test('Failed setup is tried again', () async {
      final tts = MockFlutterTts();
      when(tts.setLanguage(any)).thenThrow(PlatformException(code: 'TtsError'));
      final service = TextToSpeechService(tts: tts);

      expect(await service.speak('あ'), TextToSpeechResult.error);

      when(tts.setLanguage(any)).thenAnswer((_) async => 1);
      expect(await service.speak('あ'), TextToSpeechResult.success);
      verify(tts.speak('あ')).called(1);
    });

    group('iOS', () {
      setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
      tearDown(() => debugDefaultTargetPlatformOverride = null);

      test('Forces Japanese once before speaking', () async {
        final tts = MockFlutterTts();
        when(tts.setLanguage(any)).thenAnswer((_) async => 1);
        final service = TextToSpeechService(tts: tts);

        expect(await service.speak('あき'), TextToSpeechResult.success);
        expect(service.japaneseAvailable, true);
        verifyInOrder([
          tts.setLanguage('ja-JP'),
          tts.stop(),
          tts.speak('あき'),
        ]);

        expect(await service.speak('か'), TextToSpeechResult.success);
        verifyNever(tts.setLanguage(any));
        verify(tts.speak('か')).called(1);
      });

      test('Audio category is set before the session is activated', () async {
        final tts = MockFlutterTts();
        when(tts.setLanguage(any)).thenAnswer((_) async => 1);
        final service = TextToSpeechService(tts: tts);

        expect(await service.speak('あ'), TextToSpeechResult.success);
        verifyInOrder([
          tts.setIosAudioCategory(any, any, any),
          tts.setLanguage('ja-JP'),
          tts.stop(),
          tts.setSharedInstance(true),
          tts.speak('あ'),
        ]);

        await service.stop();
        verifyInOrder([tts.stop(), tts.setSharedInstance(false)]);
      });

      test('Only the newest call made during setup is spoken', () async {
        final tts = MockFlutterTts();
        final language = Completer<dynamic>();
        when(tts.setLanguage(any)).thenAnswer((_) => language.future);
        final service = TextToSpeechService(tts: tts);

        final results = [
          service.speak('あ'),
          service.speak('い'),
          service.speak('う'),
        ];
        language.complete(1);

        expect(await Future.wait(results), [
          TextToSpeechResult.cancelled,
          TextToSpeechResult.cancelled,
          TextToSpeechResult.success,
        ]);
        expect(verify(tts.speak(captureAny)).captured, ['う']);
      });

      test('Newer call keeps the session active', () async {
        final tts = MockFlutterTts();
        when(tts.setLanguage(any)).thenAnswer((_) async => 1);
        final activating = Completer<void>();
        final activated = Completer<dynamic>();
        when(tts.setSharedInstance(true)).thenAnswer((_) {
          if (activating.isCompleted) return Future.value(1);
          activating.complete();
          return activated.future;
        });
        final service = TextToSpeechService(tts: tts);

        final first = service.speak('あ');
        await activating.future;
        final second = service.speak('い');
        activated.complete(1);

        expect(await first, TextToSpeechResult.cancelled);
        expect(await second, TextToSpeechResult.success);
        expect(verify(tts.speak(captureAny)).captured, ['い']);
        verifyNever(tts.setSharedInstance(false));
      });

      test('Session is never activated without Japanese voice', () async {
        final tts = MockFlutterTts();
        when(tts.setLanguage(any)).thenAnswer((_) async => 0);
        final service = TextToSpeechService(tts: tts);

        expect(await service.speak('あ'), TextToSpeechResult.noJapaneseVoice);
        await service.stop();
        verifyNever(tts.setSharedInstance(any));
      });

      test('Speaks even if the best voice cannot be selected', () async {
        final tts = MockFlutterTts();
        when(tts.setLanguage(any)).thenAnswer((_) async => 1);
        when(tts.getVoices).thenThrow(PlatformException(code: 'TtsError'));
        final service = TextToSpeechService(tts: tts);

        expect(await service.speak('あ'), TextToSpeechResult.success);
        verify(tts.speak('あ')).called(1);
      });
    });

    group('Android', () {
      setUp(
        () => debugDefaultTargetPlatformOverride = TargetPlatform.android,
      );
      tearDown(() => debugDefaultTargetPlatformOverride = null);

      test('Sets Japanese before every utterance', () async {
        final engines = _FakeAndroidEngines({'default': true});
        final service = TextToSpeechService(tts: engines.tts);

        expect(await service.speak('あ'), TextToSpeechResult.success);
        clearInteractions(engines.tts);

        expect(await service.speak('い'), TextToSpeechResult.success);
        verifyInOrder([
          engines.tts.setLanguage('ja-JP'),
          engines.tts.stop(),
          engines.tts.speak('い'),
        ]);
        verifyNever(engines.tts.setEngine(any));
      });

      test('Recovers when the engine loses its connection', () async {
        final engines = _FakeAndroidEngines({'default': true, 'other': false});
        final service = TextToSpeechService(tts: engines.tts);

        expect(await service.speak('あ'), TextToSpeechResult.success);

        // A new engine instance is needed to speak again
        engines.connected = false;
        expect(await service.speak('い'), TextToSpeechResult.success);
        verifyInOrder([
          engines.tts.setEngine('other'),
          engines.tts.setEngine('default'),
          engines.tts.speak('い'),
        ]);
      });

      test('Searches engines only when something may have changed', () async {
        final engines =
            _FakeAndroidEngines({'default': false, 'google': false});
        final service = TextToSpeechService(tts: engines.tts);

        // The default engine is tried last so it stays in use
        expect(await service.speak('あ'), TextToSpeechResult.noJapaneseVoice);
        verifyInOrder([
          engines.tts.setEngine('google'),
          engines.tts.setEngine('default'),
        ]);
        clearInteractions(engines.tts);

        expect(await service.speak('あ'), TextToSpeechResult.noJapaneseVoice);
        verify(engines.tts.setLanguage('ja-JP')).called(1);
        verifyNever(engines.tts.setEngine(any));

        engines.japanese['google'] = true;
        await _setLifecycleState(AppLifecycleState.paused);
        await _setLifecycleState(AppLifecycleState.resumed);

        expect(await service.speak('あ'), TextToSpeechResult.success);
        verify(engines.tts.setEngine('google')).called(1);
        verify(engines.tts.speak('あ')).called(1);
      });

      test('Searches again after an error during the search', () async {
        final engines = _FakeAndroidEngines({'default': false, 'google': true});
        when(engines.tts.getEngines)
            .thenThrow(PlatformException(code: 'TtsError'));
        final service = TextToSpeechService(tts: engines.tts);

        expect(await service.speak('あ'), TextToSpeechResult.error);

        when(engines.tts.getEngines)
            .thenAnswer((_) async => engines.japanese.keys.toList());
        expect(await service.speak('あ'), TextToSpeechResult.success);
        verify(engines.tts.setEngine('google')).called(1);
        verify(engines.tts.speak('あ')).called(1);
      });
    });
  });
}

class _FakeAndroidEngines {
  final Map<String, bool> japanese;
  final tts = MockFlutterTts();
  String current = 'default';
  bool connected = true;

  _FakeAndroidEngines(this.japanese) {
    when(tts.getDefaultEngine).thenAnswer((_) async => 'default');
    when(tts.getEngines).thenAnswer((_) async => japanese.keys.toList());
    when(tts.setEngine(any)).thenAnswer((invocation) async {
      current = invocation.positionalArguments.first as String;
      connected = true;
    });
    when(tts.setLanguage(any)).thenAnswer(
      (_) async => connected && japanese[current]! ? 1 : 0,
    );
  }
}

Future<void> _setLifecycleState(AppLifecycleState state) async {
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
    SystemChannels.lifecycle.name,
    SystemChannels.lifecycle.codec.encodeMessage(state.toString()),
    (_) {},
  );
}
