import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../media/media.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import 'media_widgets.dart';

/// Admin: every library item by topic; edit captions, hide, paid-only.
/// New files come from the PC upload script (tool/media-upload).
class MediaAdminScreen extends StatefulWidget {
  const MediaAdminScreen({super.key});

  @override
  State<MediaAdminScreen> createState() => _MediaAdminScreenState();
}

class _MediaAdminScreenState extends State<MediaAdminScreen>
    with LoadGuard<MediaAdminScreen> {
  List<MediaItem>? _items;
  String? _topic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_items == null) _load();
  }

  Future<void> _load() => guard(() async {
    final list = await AppScope.read(context).media.everything();
    if (mounted) setState(() => _items = list);
  });

  Future<void> _save(MediaItem m) async {
    await AppScope.read(context).media.update(m);
    await _load();
  }

  Future<void> _caption(MediaItem m) async {
    final app = AppScope.read(context);
    final ctrls = {
      for (final l in ['ml', 'en', 'ta', 'hi'])
        l: TextEditingController(text: m.captions[l] ?? ''),
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.t('media.caption')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final e in ctrls.entries)
                TextField(
                  key: Key('cap-${e.key}'),
                  controller: e.value,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: e.key.toUpperCase()),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(app.t('cancel.short')),
          ),
          FilledButton(
            key: const Key('cap-save'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(app.t('media.save')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _save(
      m.copyWith(
        captions: {
          for (final e in ctrls.entries)
            if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = _items;
    final topics = {
      for (final m in items ?? const <MediaItem>[]) m.topic,
    }.toList()..sort();
    final shown = [
      for (final m in items ?? const <MediaItem>[])
        if (_topic == null || m.topic == _topic) m,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(app.t('media.admin'))),
      body: items == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Text(app.t('media.adminHint')),
                const SizedBox(height: 8),
                if (topics.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    key: const Key('media-topic'),
                    initialValue: _topic,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text('${app.t('media.all')} (${items.length})'),
                      ),
                      for (final t in topics)
                        DropdownMenuItem<String?>(
                          value: t,
                          child: Text(
                            '$t (${items.where((m) => m.topic == t).length})',
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _topic = v),
                  ),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(app.t('media.empty'))),
                  ),
                for (final (i, m) in shown.indexed)
                  Card(
                    key: Key('admin-media-${m.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => openMedia(context, shown, i),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image(
                                image: mediaImage(m.thumbUrl),
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox(
                                  width: 72,
                                  height: 72,
                                  child: Icon(Icons.image_outlined),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${m.topic} • ${m.kind}'
                                  '${m.part == null ? '' : ' • ${m.part}'}'
                                  '${m.stage == null ? '' : ' • ${m.stage}'}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Text(
                                  m.caption(app.lang.code) ??
                                      app.t('media.noCaption'),
                                ),
                                Wrap(
                                  spacing: 4,
                                  children: [
                                    FilterChip(
                                      key: Key('active-${m.id}'),
                                      label: Text(app.t('media.shown')),
                                      selected: m.active,
                                      onSelected: (v) =>
                                          _save(m.copyWith(active: v)),
                                    ),
                                    FilterChip(
                                      key: Key('paid-${m.id}'),
                                      label: Text(app.t('media.paidOnly')),
                                      selected: m.paidOnly,
                                      onSelected: (v) =>
                                          _save(m.copyWith(paidOnly: v)),
                                    ),
                                    IconButton(
                                      key: Key('caption-${m.id}'),
                                      tooltip: app.t('media.caption'),
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _caption(m),
                                    ),
                                  ],
                                ),
                              ],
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
