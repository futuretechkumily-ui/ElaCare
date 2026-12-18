import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/strings.dart';
import '../workforce/speaker.dart';

/// Turns speech into text, in the user's language.
abstract class VoiceInput {
  /// Listens once and returns what was said, or null if nothing was heard
  /// or the phone has no speech recognition. [onPartial] gets the words
  /// so far.
  Future<String?> listen(AppLang lang, {void Function(String)? onPartial});

  Future<void> stop();
}

/// Uses the phone's own speech recognition (Google on Android).
class PhoneVoiceInput implements VoiceInput {
  final SpeechToText _stt = SpeechToText();
  bool? _ready;

  @override
  Future<String?> listen(
    AppLang lang, {
    void Function(String)? onPartial,
  }) async {
    try {
      _ready ??= await _stt.initialize();
      if (_ready != true) return null;
      final done = Completer<String?>();
      var last = '';
      void finish() {
        if (!done.isCompleted) done.complete(last.trim().isEmpty ? null : last);
      }

      _stt.statusListener = (s) {
        if (s == SpeechToText.doneStatus ||
            s == SpeechToText.notListeningStatus) {
          // A final result may still come right after; wait a moment.
          Timer(const Duration(milliseconds: 400), finish);
        }
      };
      _stt.errorListener = (_) => finish();
      await _stt.listen(
        onResult: (r) {
          last = r.recognizedWords;
          onPartial?.call(last);
          if (r.finalResult) finish();
        },
        listenOptions: SpeechListenOptions(
          localeId: TtsSpeaker.locale(lang).replaceAll('-', '_'),
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 4),
          partialResults: true,
          cancelOnError: true,
        ),
      );
      return await done.future.timeout(
        const Duration(seconds: 40),
        onTimeout: () => last.trim().isEmpty ? null : last,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}

/// Returns a fixed answer; used in tests and demo.
class FakeVoiceInput implements VoiceInput {
  FakeVoiceInput([this.answer]);

  /// What the fake "hears". Null means nothing was heard.
  String? answer;
  final List<AppLang> heard = [];

  @override
  Future<String?> listen(
    AppLang lang, {
    void Function(String)? onPartial,
  }) async {
    heard.add(lang);
    if (answer != null) onPartial?.call(answer!);
    return answer;
  }

  @override
  Future<void> stop() async {}
}
