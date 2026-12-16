import 'package:flutter_tts/flutter_tts.dart';

import '../l10n/strings.dart';

/// Reads text aloud in the given language.
abstract class Speaker {
  Future<void> speak(String text, AppLang lang);
}

class TtsSpeaker implements Speaker {
  final FlutterTts _tts = FlutterTts();

  static String locale(AppLang l) => switch (l) {
    AppLang.ml => 'ml-IN',
    AppLang.ta => 'ta-IN',
    AppLang.hi => 'hi-IN',
    AppLang.en => 'en-IN',
    AppLang.or => 'or-IN',
    AppLang.bn => 'bn-IN',
  };

  @override
  Future<void> speak(String text, AppLang lang) async {
    await _tts.stop();
    await _tts.setLanguage(locale(lang));
    await _tts.setSpeechRate(0.45);
    await _tts.speak(text);
  }
}

/// Does nothing; used in tests.
class SilentSpeaker implements Speaker {
  final List<(String, AppLang)> spoken = [];
  @override
  Future<void> speak(String text, AppLang lang) async =>
      spoken.add((text, lang));
}
