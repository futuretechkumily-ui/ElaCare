import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../contact/contact.dart';
import '../../state/app_state.dart';
import 'app_theme.dart';

/// Opens a link; tests replace this to record the link instead.
Future<bool> Function(Uri) openLink = (u) =>
    launchUrl(u, mode: LaunchMode.externalApplication);

/// Call and WhatsApp buttons for one phone number.
class CallButtons extends StatelessWidget {
  const CallButtons({super.key, required this.id, required this.phone});

  /// Used in the button keys: `call-<id>`, `wa-<id>`.
  final String id;
  final String phone;

  Future<void> _open(BuildContext context, Uri uri) async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await openLink(uri);
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${app.t('call.failed')} $phone')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final wa = waNumber(phone) != null;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        OutlinedButton.icon(
          key: Key('call-$id'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => _open(context, telUri(phone)),
          icon: const Icon(Icons.call_outlined, size: 18),
          label: Text(app.t('call.call')),
        ),
        if (wa)
          OutlinedButton.icon(
            key: Key('wa-$id'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              foregroundColor: context.ink(Color(0xFF1B7F4B)),
            ),
            onPressed: () => _open(context, waUri(phone)),
            icon: const Icon(Icons.chat_outlined, size: 18),
            label: const Text('WhatsApp'),
          ),
      ],
    );
  }
}
