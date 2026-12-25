part of 'history_screens.dart';

String _farmName(List<FarmProfile> farms, String? id) =>
    farms.where((f) => f.id == id).firstOrNull?.label ?? '';

/// Requests of advisors, on top of the planter's history list.
class _RequestCards extends StatelessWidget {
  const _RequestCards({
    required this.requests,
    required this.onShare,
    required this.onDecline,
  });
  final List<HistoryRequest> requests;
  final ValueChanged<HistoryRequest> onShare;
  final ValueChanged<HistoryRequest> onDecline;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in requests)
          Card(
            key: Key('hist-request-${r.id}'),
            color: _dueColor,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    app
                        .t('hist.requestFrom')
                        .replaceAll('{name}', r.advisorName),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (r.note.isNotEmpty) Text(r.note),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      FilledButton(
                        key: Key('hist-request-share-${r.id}'),
                        style: FilledButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: _green,
                          minimumSize: const Size(88, 44),
                        ),
                        onPressed: () => onShare(r),
                        child: Text(app.t('hist.share')),
                      ),
                      TextButton(
                        key: Key('hist-request-decline-${r.id}'),
                        onPressed: () => onDecline(r),
                        child: Text(app.t('hist.decline')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The planter picks what to share and with whom, and stops sharing.
class ShareHistoryScreen extends StatefulWidget {
  const ShareHistoryScreen({super.key, this.history, this.request});

  /// Chosen first when opened from one history.
  final CropHistory? history;

  /// The request being answered.
  final HistoryRequest? request;

  @override
  State<ShareHistoryScreen> createState() => _ShareHistoryScreenState();
}

typedef _ShareData = ({
  List<HistoryAdvisor> advisors,
  List<HistoryShare> shares,
  List<CropHistory> histories,
  List<FarmProfile> farms,
});

class _ShareHistoryScreenState extends State<ShareHistoryScreen>
    with LoadGuard<ShareHistoryScreen> {
  _ShareData? _data;
  HistoryAdvisor? _advisor;
  late String? _historyId = widget.history?.id;
  String? _farmId;
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null) _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final me = app.profile!.id;
    final advisors = List.of(await app.historyShare.advisors());
    final r = widget.request;
    // An officer who asked is not in the list of advisors.
    if (r != null && !advisors.any((a) => a.id == r.advisorId)) {
      advisors.insert(0, (id: r.advisorId, name: r.advisorName));
    }
    final data = (
      advisors: advisors,
      shares: await app.historyShare.shares(me),
      histories: await app.history.list(me),
      farms: await app.farms.list(me),
    );
    if (!mounted) return;
    setState(() {
      _data = data;
      _advisor ??= r != null
          ? advisors.firstWhere((a) => a.id == r.advisorId)
          : advisors.length == 1
          ? advisors.single
          : null;
      if (_historyId == null && _farmId == null && data.histories.length == 1) {
        _historyId = data.histories.single.id;
      }
    });
  });

  Future<void> _run(Future<void> Function(AppState app) work) async {
    setState(() => _busy = true);
    try {
      await work(AppScope.of(context));
    } catch (e) {
      if (mounted) _tell(context, _failKey(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() => _run((app) async {
    await app.historyShare.share(
      app.profile!.id,
      _advisor!,
      historyId: _historyId,
      farmId: _farmId,
      note: _note.text.trim(),
    );
    if (!mounted) return;
    _tell(context, 'hist.shareDone');
    Navigator.of(context).pop();
  });

  Future<void> _stop(HistoryShare s) => _run((app) async {
    await app.historyShare.stop(s);
    await _load();
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = _data;
    final bold = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('hist.shareTitle'))),
      body: d == null
          ? loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (d.shares.isNotEmpty) ...[
                  Text(app.t('hist.sharedNow'), style: bold),
                  for (final s in d.shares)
                    ListTile(
                      key: Key('hist-share-${s.id}'),
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.visibility,
                        color: context.ink(_green),
                      ),
                      title: Text(s.advisorName),
                      subtitle: Text(
                        s.farmId != null
                            ? app
                                  .t('hist.wholeFarm')
                                  .replaceAll(
                                    '{farm}',
                                    _farmName(d.farms, s.farmId),
                                  )
                            : d.histories
                                      .where((h) => h.id == s.historyId)
                                      .firstOrNull
                                      ?.name ??
                                  '',
                      ),
                      trailing: TextButton(
                        key: Key('hist-stop-${s.id}'),
                        onPressed: _busy ? null : () => _stop(s),
                        child: Text(app.t('hist.stop')),
                      ),
                    ),
                  const Divider(height: 32),
                ],
                Text(app.t('hist.shareWhat'), style: bold),
                if (d.histories.isEmpty) Text(app.t('hist.empty')),
                for (final h in d.histories)
                  _radio(
                    context,
                    'hist-what-${h.name}',
                    h.name,
                    _farmName(d.farms, h.farmId),
                    _historyId == h.id,
                    () => setState(() {
                      _historyId = h.id;
                      _farmId = null;
                    }),
                  ),
                // Only farms that have a history can be shared whole.
                for (final f in d.farms)
                  if (d.histories.any((h) => h.farmId == f.id))
                    _radio(
                      context,
                      'hist-farm-${f.id}',
                      app.t('hist.wholeFarm').replaceAll('{farm}', f.label),
                      app.t('hist.wholeFarmHint'),
                      _farmId == f.id,
                      () => setState(() {
                        _farmId = f.id;
                        _historyId = null;
                      }),
                    ),
                const SizedBox(height: 16),
                Text(app.t('hist.shareWho'), style: bold),
                if (d.advisors.isEmpty) Text(app.t('hist.noAdvisor')),
                for (final a in d.advisors)
                  _radio(
                    context,
                    'hist-advisor-${a.id}',
                    a.name,
                    null,
                    _advisor?.id == a.id,
                    () => setState(() => _advisor = a),
                  ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('hist-share-note'),
                  controller: _note,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: app.t('hist.shareNote'),
                    counterText: '',
                    suffixIcon: MicButton(
                      key: const Key('mic-hist-share'),
                      controller: _note,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  app.t('hist.shareInfo'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('hist-share-send'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: _green,
                  ),
                  onPressed:
                      _busy ||
                          _advisor == null ||
                          (_historyId == null && _farmId == null)
                      ? null
                      : _share,
                  icon: const Icon(Icons.share_outlined),
                  label: Text(app.t('hist.share')),
                ),
              ],
            ),
    );
  }
}

/// Histories planters have shared with the signed-in advisor.
class SharedHistoriesScreen extends StatefulWidget {
  const SharedHistoriesScreen({super.key});

  @override
  State<SharedHistoriesScreen> createState() => _SharedHistoriesScreenState();
}

class _SharedHistoriesScreenState extends State<SharedHistoriesScreen> {
  Future<List<SharedHistory>>? _all;

  void _load() {
    final app = AppScope.of(context);
    _all = _find(app);
  }

  /// Without the planters who keep this advisor; those are in "My planters".
  Future<List<SharedHistory>> _find(AppState app) async {
    final me = app.profile!.id;
    final mine = {
      for (final p in await app.myAdvisor.planters(me))
        if (p.active) p.ownerId,
    };
    return [
      for (final h in await app.historyShare.sharedWith(me))
        if (!mine.contains(h.ownerId)) h,
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _all ?? _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('hist.sharedTitle'))),
      body: FutureLoad<List<SharedHistory>>(
        future: _all!,
        onRetry: () => setState(_load),
        builder: (context, list) => list.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    app.t('hist.sharedNone'),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final s in list)
                    Card(
                      child: ListTile(
                        key: Key('shared-${s.history.name}'),
                        leading: Icon(
                          Icons.timeline,
                          color: context.ink(_green),
                        ),
                        title: Text(
                          s.planterName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            s.history.name,
                            if (s.farmLabel.isNotEmpty) s.farmLabel,
                            if (s.note.isNotEmpty) s.note,
                          ].join('\n'),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => SharedHistoryScreen(shared: s),
                            ),
                          );
                          if (mounted) setState(_load);
                        },
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// One shared history: read it, compare, and write advice.
class SharedHistoryScreen extends StatefulWidget {
  const SharedHistoryScreen({super.key, required this.shared, this.planter});
  final SharedHistory shared;

  /// Set when the planter keeps this advisor: then a suggestion is written
  /// in place of advice.
  final LinkedPlanter? planter;

  @override
  State<SharedHistoryScreen> createState() => _SharedHistoryScreenState();
}

class _SharedHistoryScreenState extends State<SharedHistoryScreen>
    with LoadGuard<SharedHistoryScreen> {
  List<HistoryEntry>? _entries;
  final _advice = TextEditingController();
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entries == null) _load();
  }

  @override
  void dispose() {
    _advice.dispose();
    super.dispose();
  }

  Future<void> _load() => guard(() async {
    final list = await AppScope.of(context).historyShare.entries(widget.shared);
    if (mounted) setState(() => _entries = list);
  });

  Future<void> _send() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    setState(() => _busy = true);
    try {
      await app.historyShare.advise(
        (id: me.id, name: me.name),
        widget.shared,
        _advice.text,
      );
      _advice.clear();
      if (mounted) _tell(context, 'adv.sent');
      await _load();
    } catch (e) {
      if (mounted) _tell(context, _failKey(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = widget.shared;
    final h = s.history;
    final entries = _entries;
    final age = h.ageOn(dayOnly(DateTime.now()));
    final acres = s.acres;
    return Scaffold(
      appBar: AppBar(title: Text(s.planterName)),
      body: entries == null
          ? loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: context.tint(Color(0xFFE8F1EA)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          h.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (s.farmLabel.isNotEmpty) Text(s.farmLabel),
                        if (acres != null && acres > 0)
                          Text(
                            app
                                .t('hist.acres')
                                .replaceAll(
                                  '{n}',
                                  acres == acres.roundToDouble()
                                      ? acres.toStringAsFixed(0)
                                      : '$acres',
                                ),
                          ),
                        if (s.plants != null)
                          Text(
                            app
                                .t('hist.plants')
                                .replaceAll('{n}', '${s.plants}'),
                          ),
                        if (age != null) Text(_age(app, age)),
                        if (s.note.isNotEmpty) ...[
                          const Divider(),
                          Text(s.note, key: const Key('shared-note')),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('shared-compare'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: photoSets(entries).length < 2
                      ? null
                      : () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) =>
                                CompareScreen(entries: entries, ai: false),
                          ),
                        ),
                  icon: const Icon(Icons.compare),
                  label: Text(app.t('hist.compare')),
                ),
                const SizedBox(height: 16),
                if (widget.planter case final p?)
                  FilledButton.icon(
                    key: const Key('shared-suggest'),
                    style: FilledButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _green,
                    ),
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) =>
                            SuggestionFormScreen(planter: p, history: h),
                      ),
                    ),
                    icon: const Icon(Icons.add_comment_outlined),
                    label: Text(app.t('myadv.write')),
                  )
                else ...[
                  TextField(
                    key: const Key('shared-advice'),
                    controller: _advice,
                    minLines: 2,
                    maxLines: 6,
                    maxLength: 2000,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: app.t('hist.adviceWrite'),
                      counterText: '',
                      suffixIcon: MicButton(
                        key: const Key('mic-shared-advice'),
                        controller: _advice,
                        onDone: () => setState(() {}),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    key: const Key('shared-send'),
                    style: FilledButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _green,
                    ),
                    onPressed: _busy || _advice.text.trim().isEmpty
                        ? null
                        : _send,
                    icon: const Icon(Icons.send),
                    label: Text(app.t('hist.adviceSend')),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  app.t('hist.timeline'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (entries.isEmpty) Text(app.t('hist.sharedEmpty')),
                for (final e in entries) _EntryCard(history: h, entry: e),
              ],
            ),
    );
  }
}

/// On a planter's question: asks for the planter's history, or says how the
/// request stands.
class RequestHistoryButton extends StatefulWidget {
  const RequestHistoryButton({super.key, required this.caseId});
  final String caseId;

  @override
  State<RequestHistoryButton> createState() => _RequestHistoryButtonState();
}

class _RequestHistoryButtonState extends State<RequestHistoryButton> {
  HistoryRequestStatus? _status;
  bool _loaded = false;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    try {
      final s = await app.historyShare.requestStatus(
        app.profile!.id,
        widget.caseId,
      );
      if (mounted) {
        setState(() {
          _status = s;
          _loaded = true;
        });
      }
    } catch (_) {
      // The question itself can still be answered.
    }
  }

  Future<void> _request() async {
    final app = AppScope.of(context);
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _RequestDialog(),
    );
    if (note == null || !mounted) return;
    final me = app.profile!;
    try {
      await app.historyShare.request(
        (id: me.id, name: me.name),
        widget.caseId,
        note,
      );
      await _load();
    } catch (e) {
      if (mounted) _tell(context, _failKey(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final app = AppScope.of(context);
    return switch (_status) {
      null => OutlinedButton.icon(
        key: const Key('case-request-history'),
        onPressed: _request,
        icon: const Icon(Icons.timeline),
        label: Text(app.t('hist.request')),
      ),
      HistoryRequestStatus.shared => OutlinedButton.icon(
        key: const Key('case-open-shared'),
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const SharedHistoriesScreen()),
        ),
        icon: const Icon(Icons.timeline),
        label: Text(app.t('hist.sharedTitle')),
      ),
      final s => Text(
        app.t(
          s == HistoryRequestStatus.open ? 'hist.requested' : 'hist.declined',
        ),
        key: const Key('case-request-status'),
      ),
    };
  }
}

class _RequestDialog extends StatefulWidget {
  const _RequestDialog();

  @override
  State<_RequestDialog> createState() => _RequestDialogState();
}

class _RequestDialogState extends State<_RequestDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('hist.request')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(app.t('hist.requestHow')),
            const SizedBox(height: 12),
            TextField(
              key: const Key('hist-request-note'),
              controller: _note,
              maxLines: 3,
              minLines: 1,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: app.t('hist.requestNote'),
                counterText: '',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(app.t('hist.cancel')),
        ),
        TextButton(
          key: const Key('hist-request-send'),
          onPressed: () => Navigator.of(context).pop(_note.text),
          child: Text(app.t('hist.requestSend')),
        ),
      ],
    );
  }
}
