import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum TextToSpeechResult {
  success,
  noJapaneseVoice,
  error,
  cancelled,
}

class TextToSpeechService {
  static const japaneseLanguage = 'ja-JP';

  final FlutterTts _tts;

  Future<bool>? _setUpFuture;
  bool _canSearchAndroidEngines = true;
  int _stopCount = 0;
  int _speakCount = 0;

  TextToSpeechService({@visibleForTesting FlutterTts? tts})
      : _tts = tts ?? FlutterTts() {
    if (_isAndroid) {
      AppLifecycleListener(onShow: () => _canSearchAndroidEngines = true);
    }
  }

  bool? get japaneseAvailable => _japaneseAvailable;
  bool? _japaneseAvailable;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;
  bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  Future<TextToSpeechResult> speak(String text) async {
    if (text.isEmpty) return TextToSpeechResult.success;

    // Setup can take seconds, during which the user may leave the page or tap
    // something else. Only the newest call may speak, because iOS queues
    // utterances instead of replacing the current one.
    final stopCount = _stopCount;
    final speakCount = ++_speakCount;
    bool superseded() => _speakCount != speakCount;
    bool cancelled() => _stopCount != stopCount || superseded();

    try {
      final ready = await _prepare();
      if (cancelled()) return TextToSpeechResult.cancelled;
      if (!ready) return TextToSpeechResult.noJapaneseVoice;

      await _tts.stop();
      if (cancelled()) return TextToSpeechResult.cancelled;
      // Activate the audio session only now that its category is set. The
      // plugin deactivates it again when the utterance finishes.
      if (_isIOS) await _tts.setSharedInstance(true);
      if (cancelled()) {
        // stop() may have released the session before it was activated. A newer
        // call needs the session, so leave it active in that case.
        if (_isIOS && !superseded()) await _tts.setSharedInstance(false);
        return TextToSpeechResult.cancelled;
      }
      await _tts.speak(text);
      return TextToSpeechResult.success;
    } catch (_) {
      return cancelled()
          ? TextToSpeechResult.cancelled
          : TextToSpeechResult.error;
    }
  }

  Future<void> stop() async {
    _stopCount++;
    // Nothing can be playing unless a Japanese voice was set up
    if (_japaneseAvailable != true) return;
    try {
      await _tts.stop();
      // The plugin only deactivates the iOS audio session when an utterance
      // finishes, not when it is cancelled, so release it here. Otherwise
      // other apps' audio would stay ducked.
      if (_isIOS) await _tts.setSharedInstance(false);
    } catch (_) {}
  }

  Future<bool> _prepare() async {
    if (!await _initialize()) return false;
    if (!_isAndroid) return true;

    // flutter_tts quietly replaces its Android engine instance when the
    // connection to the engine drops, and the new instance uses the device's
    // language. Setting Japanese before every utterance undoes that.
    if (await _setJapanese()) return true;

    // The engine lost its Japanese voice or its connection. Set up again and
    // let the engine search replace the broken engine instance.
    _japaneseAvailable = null;
    _canSearchAndroidEngines = true;
    return _initialize();
  }

  Future<bool> _initialize() async {
    if (_japaneseAvailable == true) return true;
    // When no voice was found before, look again so users can install one
    // without restarting the app
    return _setUpFuture ??= _runSetUp();
  }

  Future<bool> _runSetUp() async {
    try {
      return _japaneseAvailable = await _setUp();
    } finally {
      _setUpFuture = null;
    }
  }

  Future<bool> _setUp() async {
    if (_isIOS) {
      // Play even when the silent switch is on since the user explicitly
      // asked to hear the word, and lower other audio instead of stopping it.
      // This must happen before the session is first activated, because
      // activating it with the default category stops other apps' audio.
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
          IosTextToSpeechAudioCategoryOptions
              .interruptSpokenAudioAndMixWithOthers,
        ],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }

    if (_isAndroid) return _setUpAndroid();

    if (!await _setJapanese()) return false;
    if (_isIOS) {
      try {
        await _selectBestIosVoice();
      } catch (_) {
        // The default Japanese voice set above can still be used
      }
    }
    return true;
  }

  Future<bool> _setJapanese() async {
    // Returns 1 only if the engine has a usable Japanese voice. On Android a
    // language whose voice data is missing counts as unavailable.
    return await _tts.setLanguage(japaneseLanguage) == 1;
  }

  Future<bool> _setUpAndroid() async {
    if (await _setJapanese()) return true;

    // Searching is slow and flutter_tts never shuts down the engine instances
    // it replaces, so only search again once something may have changed: the
    // user returned to the app or the engine in use stopped working
    if (!_canSearchAndroidEngines) return false;
    _canSearchAndroidEngines = false;
    try {
      return await _searchAndroidEngines();
    } catch (_) {
      // The search did not finish, so the next tap should search again
      // rather than report that no engine has Japanese
      _canSearchAndroidEngines = true;
      rethrow;
    }
  }

  /// Android devices can have several engines (e.g. Samsung and Google) and
  /// the default one may lack Japanese, so try each of them
  Future<bool> _searchAndroidEngines() async {
    final defaultEngine = await _tts.getDefaultEngine;
    final engines = await _tts.getEngines;
    if (engines is! List) return false;

    // The default engine goes last. Switching to it replaces an engine
    // instance that may have lost its connection, and when no engine has
    // Japanese it stays in use for the quick check on later taps, since it is
    // where users are most likely to install a voice.
    final candidates = [
      for (final engine in engines)
        if (engine is String && engine != defaultEngine) engine,
      if (defaultEngine is String) defaultEngine,
    ];

    for (final engine in candidates) {
      try {
        await _tts.setEngine(engine);
      } on PlatformException {
        continue;
      }
      if (await _setJapanese()) return true;
    }

    return false;
  }

  /// iOS ships a compact Japanese voice but users may have downloaded an
  /// enhanced or premium one which sounds much more natural
  Future<void> _selectBestIosVoice() async {
    final voices = await _tts.getVoices;
    if (voices is! List) return;

    Map<String, String>? best;
    int bestRank = -1;
    for (final voice in voices) {
      if (voice is! Map) continue;
      final locale = voice['locale']?.toString() ?? '';
      if (!locale.toLowerCase().startsWith('ja')) continue;
      final rank = switch (voice['quality']?.toString()) {
        'premium' => 2,
        'enhanced' => 1,
        _ => 0,
      };
      if (rank > bestRank) {
        bestRank = rank;
        best = voice.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
    }

    if (best != null && bestRank > 0) await _tts.setVoice(best);
  }
}
