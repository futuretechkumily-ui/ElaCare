import 'package:flutter_tts/flutter_tts.dart';

import '../l10n/strings.dart';
import 'speech_text.dart';

/// Reads text aloud in the given language.
abstract class Speaker {
  Future<void> speak(String text, AppLang lang);

  /// Whether the phone has a voice for [lang].
  Future<bool> canSpeak(AppLang lang);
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
  Future<bool> canSpeak(AppLang lang) async {
    try {
      final ok = await _tts.isLanguageAvailable(locale(lang));
      return ok == true || ok == 1;
    } catch (_) {
      return true;
    }
  }

  @override
  Future<void> speak(String text, AppLang lang) async {
    await _tts.stop();
    await _tts.setLanguage(locale(lang));
    await _tts.setSpeechRate(0.45);
    await _tts.speak(forSpeech(text, lang));
  }
}

/// Does nothing; used in tests.
class SilentSpeaker implements Speaker {
  final List<(String, AppLang)> spoken = [];

  /// Languages this fake phone has no voice for.
  final Set<AppLang> missing = {};

  @override
  Future<bool> canSpeak(AppLang lang) async => !missing.contains(lang);

  @override
  Future<void> speak(String text, AppLang lang) async =>
      spoken.add((text, lang));
}
