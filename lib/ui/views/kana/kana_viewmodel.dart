import 'package:flutter/services.dart';
import 'package:kana_kit/kana_kit.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/app/app.router.dart';
import 'package:sagase/utils/text_to_speech_mixin.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class KanaViewModel extends BaseViewModel with TextToSpeechMixin {
  final _navigationService = locator<NavigationService>();
  final _snackbarService = locator<SnackbarService>();
  final _kanaKit = const KanaKit();

  bool showHiragana = true;

  void toggleKana() {
    showHiragana = !showHiragana;
    notifyListeners();
  }

  void navigateToKanaPractice() {
    _navigationService.navigateTo(Routes.kanaPracticeView);
  }

  // Always speak katakana because a lone hiragana can be read as a particle
  Future<void> speakKana(String kana) =>
      speakJapanese(_kanaKit.toKatakana(kana));

  void copyKana(String kana) {
    Clipboard.setData(ClipboardData(text: kana));
    if (!_snackbarService.isSnackbarOpen) {
      _snackbarService.showSnackbar(
        message: '$kana copied to clipboard',
        duration: const Duration(seconds: 1),
      );
    }
  }

  @override
  void dispose() {
    stopSpeaking();
    super.dispose();
  }
}
