import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import 'app_theme.dart';

/// Mic button for a text field: the user speaks and the words are added
/// to [controller].
class MicButton extends StatelessWidget {
  const MicButton({super.key, required this.controller, this.onDone});
  final TextEditingController controller;

  /// Called after text was added (for example to run a search).
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return IconButton(
      tooltip: app.t('voice.speak'),
      icon: const Icon(Icons.mic_none_outlined),
      onPressed: () async {
        final said = await listenOnce(context);
        if (said == null) return;
        final old = controller.text.trim();
        controller.text = old.isEmpty ? said : '$old $said';
        controller.selection = TextSelection.collapsed(
          offset: controller.text.length,
        );
        onDone?.call();
      },
    );
  }
}

/// Shows a "speak now" dialog and returns the words heard, or null.
Future<String?> listenOnce(BuildContext context) async {
  final app = AppScope.of(context);
  final partial = ValueNotifier<String>('');
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context);
  var open = true;
  unawaited(
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        key: const Key('voice-dialog'),
        title: Row(
          children: [
            Icon(Icons.mic, color: context.ink(Color(0xFFB3261E))),
            const SizedBox(width: 8),
            Expanded(child: Text(app.t('voice.listening'))),
          ],
        ),
        content: ValueListenableBuilder<String>(
          valueListenable: partial,
          builder: (_, v, _) => Text(
            v.isEmpty ? app.t('voice.hint') : v,
            style: const TextStyle(fontSize: 18),
          ),
        ),
        actions: [
          TextButton(
            key: const Key('voice-stop'),
            onPressed: () => app.voice.stop(),
            child: Text(app.t('voice.done')),
          ),
        ],
      ),
    ).then((_) => open = false),
  );
  final said = await app.voice.listen(
    app.lang,
    onPartial: (w) => partial.value = w,
  );
  if (open) nav.pop();
  partial.dispose();
  if (said == null) {
    messenger.showSnackBar(SnackBar(content: Text(app.t('voice.nothing'))));
  }
  return said;
}

/// Reads [text] aloud in the app language.
class SpeakButton extends StatelessWidget {
  const SpeakButton({super.key, required this.text, this.color});
  final String Function() text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return IconButton(
      tooltip: app.t('voice.read'),
      color: color,
      icon: const Icon(Icons.volume_up_outlined),
      onPressed: () => speakText(context, text()),
    );
  }
}

/// Plain text for reading aloud: drops "## " headings marks and bullets.
String speechOf(String text) => text
    .split('\n')
    .map((l) => l.replaceFirst(RegExp(r'^(## |• |- )'), '').trim())
    .where((l) => l.isNotEmpty)
    .join('.\n');

/// Speaks [text] in the app language, or says the phone has no voice.
Future<void> speakText(BuildContext context, String text) async {
  final app = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (!await app.speaker.canSpeak(app.lang)) {
    messenger.showSnackBar(SnackBar(content: Text(app.t('wf.noVoice'))));
    return;
  }
  await app.speaker.speak(text, app.lang);
}
