import 'dart:io';

import 'package:sagase/app/app.dialogs.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/services/text_to_speech_service.dart';
import 'package:stacked_services/stacked_services.dart';

mixin TextToSpeechMixin {
  final _textToSpeechService = locator<TextToSpeechService>();

  bool _showingNoVoiceDialog = false;

  Future<void> speakJapanese(String text) async {
    final result = await _textToSpeechService.speak(text);
    switch (result) {
      case TextToSpeechResult.success:
      case TextToSpeechResult.cancelled:
        break;
      case TextToSpeechResult.noJapaneseVoice:
        await _showNoJapaneseVoiceDialog();
      case TextToSpeechResult.error:
        locator<SnackbarService>().showSnackbar(
          message: 'Failed to play pronunciation',
          duration: const Duration(seconds: 2),
        );
    }
  }

  Future<void> stopSpeaking() => _textToSpeechService.stop();

  Future<void> _showNoJapaneseVoiceDialog() async {
    if (_showingNoVoiceDialog) return;
    _showingNoVoiceDialog = true;
    await locator<DialogService>().showCustomDialog(
      variant: DialogType.info,
      title: 'Japanese voice not found',
      description: Platform.isIOS
          ? 'Pronunciation needs a Japanese voice. Add one in the Settings app under Accessibility > Spoken Content > Voices > Japanese, then try again.'
          : 'Pronunciation needs a Japanese voice. In your device settings, open Text-to-speech output (usually under Accessibility or General management), choose an engine such as Speech Services by Google, and install the Japanese voice data. Then try again.',
      mainButtonTitle: 'Close',
      barrierDismissible: true,
    );
    _showingNoVoiceDialog = false;
  }
}
