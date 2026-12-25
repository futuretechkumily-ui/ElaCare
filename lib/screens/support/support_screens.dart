import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/extras.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../../support/support.dart';
import '../common/call_buttons.dart';
import '../common/future_load.dart';
import '../common/app_theme.dart';

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

String _time(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}-${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}

/// Picks a screenshot or photo for a support message. Tests replace it.
Future<(Uint8List, String)?> Function(ImageSource source) pickSupportFile =
    (source) async {
      final f = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1800,
        imageQuality: 80,
      );
      if (f == null) return null;
      return (await f.readAsBytes(), f.name);
    };

/// Text chat with the ElaCare support team. With [userId] an admin
/// answers that user's conversation.
class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key, this.userId, this.userName});
  final String? userId;
  final String? userName;

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  late Future<List<SupportMessage>> _load;
  Uint8List? _file;
  String? _fileName;
  bool _sending = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _reload();
    // New answers show up without leaving the screen.
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && !_sending) setState(_reload);
    });
  }

  void _reload() {
    final app = AppScope.read(context);
    _load = app.support.messages(app.profile!, userId: widget.userId);
    unawaited(
      app.support
          .markRead(app.profile!, userId: widget.userId)
          .catchError((_) {}),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    final app = AppScope.read(context);
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('sup-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(app.t('sup.gallery')),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              key: const Key('sup-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(app.t('sup.camera')),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (src == null) return;
    final picked = await pickSupportFile(src);
    if (picked == null || !mounted) return;
    if (picked.$1.length > supportMaxFile) {
      _toast(context, app.t('sup.tooBig'));
      return;
    }
    setState(() {
      _file = picked.$1;
      _fileName = picked.$2;
    });
  }

  Future<void> _send() async {
    final app = AppScope.read(context);
    final body = _text.text.trim();
    if (body.isEmpty && _file == null) return;
    setState(() => _sending = true);
    try {
      await app.support.send(
        app.profile!,
        body,
        userId: widget.userId,
        file: _file,
        fileName: _fileName,
      );
      _text.clear();
      if (!mounted) return;
      setState(() {
        _file = null;
        _fileName = null;
        _reload();
      });
    } catch (_) {
      if (mounted) _toast(context, app.t('sup.failed'));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _open(SupportMessage m) async {
    final app = AppScope.read(context);
    if (m.fileBytes != null) {
      await showDialog<void>(
        context: context,
        builder: (_) => Dialog(child: Image.memory(m.fileBytes!)),
      );
      return;
    }
    final url = await app.support.fileUrl(m);
    if (url != null) await openLink(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final staffView = widget.userId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          staffView
              ? (widget.userName ?? app.t('sup.title'))
              : app.t('sup.title'),
        ),
        actions: [
          if (staffView)
            IconButton(
              key: const Key('sup-close'),
              tooltip: app.t('sup.closeThread'),
              icon: const Icon(Icons.task_alt),
              onPressed: () async {
                await app.support.adminClose(widget.userId!, true);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureLoad<List<SupportMessage>>(
              future: _load,
              onRetry: () => setState(_reload),
              builder: (context, list) {
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        app.t('sup.empty'),
                        key: const Key('sup-empty'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scroll.hasClients) {
                    _scroll.jumpTo(_scroll.position.maxScrollExtent);
                  }
                });
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final m = list[i];
                    // My own messages on the right.
                    final mine = m.fromStaff == staffView;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        key: Key('sup-msg-${m.id}'),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(10),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        decoration: BoxDecoration(
                          color: mine
                              ? context.tint(Color(0xFFDCF3E4))
                              : context.tint(Colors.grey.shade200),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (m.fromStaff && !staffView)
                              Text(
                                app.t('sup.team'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            if (m.hasFile)
                              TextButton.icon(
                                key: Key('sup-file-${m.id}'),
                                onPressed: () => _open(m),
                                icon: Icon(
                                  m.isImage
                                      ? Icons.image_outlined
                                      : Icons.attach_file,
                                ),
                                label: Text(
                                  m.fileName ?? app.t('sup.file'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            if (m.body.isNotEmpty) Text(m.body),
                            const SizedBox(height: 2),
                            Text(
                              _time(m.at),
                              style: TextStyle(
                                fontSize: 10,
                                color: context.ink(Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_file != null)
            ListTile(
              key: const Key('sup-attached'),
              dense: true,
              leading: const Icon(Icons.image_outlined),
              title: Text(_fileName ?? app.t('sup.file')),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() {
                  _file = null;
                  _fileName = null;
                }),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('sup-attach'),
                    tooltip: app.t('sup.attach'),
                    icon: const Icon(Icons.attach_file),
                    onPressed: _sending ? null : _attach,
                  ),
                  Expanded(
                    child: TextField(
                      key: const Key('sup-text'),
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 4000,
                      decoration: InputDecoration(
                        hintText: app.t('sup.hint'),
                        counterText: '',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('sup-send'),
                    tooltip: app.t('sup.send'),
                    icon: const Icon(Icons.send),
                    onPressed: _sending ? null : _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Admin: every support conversation, open ones first.
class AdminSupportScreen extends StatefulWidget {
  const AdminSupportScreen({super.key});

  @override
  State<AdminSupportScreen> createState() => _AdminSupportScreenState();
}

class _AdminSupportScreenState extends State<AdminSupportScreen> {
  late Future<List<SupportThread>> _load;

  @override
  void initState() {
    super.initState();
    _load = AppScope.read(context).support.adminThreads();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('sup.inbox'))),
      body: FutureLoad<List<SupportThread>>(
        future: _load,
        onRetry: () => setState(() {
          _load = app.support.adminThreads();
        }),
        builder: (context, list) => list.isEmpty
            ? Center(child: Text(app.t('sup.inboxEmpty')))
            : RefreshIndicator(
                onRefresh: () async {
                  setState(() {
                    _load = app.support.adminThreads();
                  });
                  await _load;
                },
                child: ListView(
                  children: [
                    for (final t in list)
                      ListTile(
                        key: Key('sup-thread-${t.userId}'),
                        leading: CircleAvatar(
                          child: Icon(t.role?.icon ?? Icons.person_outline),
                        ),
                        title: Text(
                          t.name,
                          style: TextStyle(
                            fontWeight: t.unread > 0
                                ? FontWeight.w800
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          '${t.role == null ? '' : '${app.t(t.role!.labelKey)} · '}'
                          '${t.lastText}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _time(t.lastAt),
                              style: const TextStyle(fontSize: 11),
                            ),
                            if (t.unread > 0)
                              Badge(label: Text('${t.unread}'))
                            else if (!t.open)
                              Text(
                                app.t('sup.closed'),
                                style: const TextStyle(fontSize: 11),
                              ),
                          ],
                        ),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SupportChatScreen(
                                userId: t.userId,
                                userName: t.name,
                              ),
                            ),
                          );
                          if (!mounted) return;
                          setState(() {
                            _load = app.support.adminThreads();
                          });
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Admin: GST numbers waiting for a check on the GST portal.
class AdminGstScreen extends StatefulWidget {
  const AdminGstScreen({super.key});

  @override
  State<AdminGstScreen> createState() => _AdminGstScreenState();
}

class _AdminGstScreenState extends State<AdminGstScreen> {
  GstStatus _tab = GstStatus.pending;
  late Future<List<GstInfo>> _load;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _load = AppScope.read(context).extras.adminGstList(status: _tab);
  }

  Future<void> _decide(GstInfo g, bool ok) async {
    final app = AppScope.read(context);
    final note = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.t(ok ? 'gst.approve' : 'gst.reject')),
        content: TextField(
          key: const Key('gst-note'),
          controller: note,
          decoration: InputDecoration(labelText: app.t('gst.note')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(app.t('cancel.short')),
          ),
          FilledButton(
            key: const Key('gst-decide-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(app.t(ok ? 'gst.approve' : 'gst.reject')),
          ),
        ],
      ),
    );
    if (go != true || !mounted) {
      note.dispose();
      return;
    }
    try {
      await app.extras.adminDecideGst(g.userId!, ok, note.text);
      if (!mounted) return;
      setState(_reload);
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      note.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('gst.adminTitle'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: SegmentedButton<GstStatus>(
              segments: [
                for (final s in [
                  GstStatus.pending,
                  GstStatus.verified,
                  GstStatus.rejected,
                ])
                  ButtonSegment(
                    value: s,
                    label: Text(app.t('gst.tab.${s.name}')),
                  ),
              ],
              selected: {_tab},
              onSelectionChanged: (v) => setState(() {
                _tab = v.first;
                _reload();
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              app.t('gst.adminHelp'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: FutureLoad<List<GstInfo>>(
              future: _load,
              onRetry: () => setState(_reload),
              builder: (context, list) => list.isEmpty
                  ? Center(child: Text(app.t('gst.none')))
                  : ListView(
                      padding: const EdgeInsets.all(8),
                      children: [
                        for (final g in list)
                          Card(
                            key: Key('gst-row-${g.userId}'),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g.userName ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (g.role != null)
                                    Text(app.t(g.role!.labelKey)),
                                  SelectableText(
                                    g.gstin ?? '',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  if (g.legalName != null) Text(g.legalName!),
                                  if (g.note != null)
                                    Text('${app.t('gst.note')}: ${g.note}'),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () => openLink(
                                          Uri.parse(
                                            'https://services.gst.gov.in/services/searchtp',
                                          ),
                                        ),
                                        icon: const Icon(Icons.open_in_new),
                                        label: Text(app.t('gst.portal')),
                                      ),
                                      if (g.status != GstStatus.verified)
                                        FilledButton(
                                          key: Key('gst-ok-${g.userId}'),
                                          onPressed: () => _decide(g, true),
                                          child: Text(app.t('gst.approve')),
                                        ),
                                      if (g.status != GstStatus.rejected)
                                        TextButton(
                                          key: Key('gst-no-${g.userId}'),
                                          onPressed: () => _decide(g, false),
                                          child: Text(app.t('gst.reject')),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Admin home: pops a message when a new support chat arrives while the
/// app is open (checks every 30 seconds and whenever a push comes in).
class SupportWatcher extends StatefulWidget {
  const SupportWatcher({super.key, this.every = const Duration(seconds: 30)});
  final Duration every;

  @override
  State<SupportWatcher> createState() => _SupportWatcherState();
}

class _SupportWatcherState extends State<SupportWatcher> {
  Timer? _timer;
  int? _seen;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.every, (_) => _check());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppScope.of(context); // rebuild (and check) when a push arrives
    _check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_busy || !mounted) return;
    _busy = true;
    try {
      final app = AppScope.read(context);
      final list = await app.support.adminThreads();
      final unread = list.fold<int>(0, (s, t) => s + t.unread);
      final first = _seen == null;
      final grew = !first && unread > _seen!;
      _seen = unread;
      if (!mounted || !(grew || (first && unread > 0))) return;
      final t = list.firstWhere((t) => t.unread > 0);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            key: const Key('sup-popup'),
            duration: const Duration(seconds: 8),
            content: Text(
              '${app.t('sup.newFrom')} ${t.name}: ${t.lastText}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            action: SnackBarAction(
              label: app.t('sup.open'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      SupportChatScreen(userId: t.userId, userName: t.name),
                ),
              ),
            ),
          ),
        );
    } catch (_) {
      // Quiet: the bell still shows support messages.
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
