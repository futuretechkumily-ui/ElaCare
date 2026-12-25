part of 'history_screens.dart';

const _red = Color(0xFFB3261E);

/// Says why a step of "My advisor" was refused.
String _linkFailKey(Object e) {
  final code = MyAdvisorException.codeOf(e);
  return code == null ? _failKey(e) : 'myadv.err.$code';
}

IconData _suggestionIcon(SuggestionKind k) => switch (k) {
  SuggestionKind.spray => Icons.sanitizer_outlined,
  SuggestionKind.fertilizer => Icons.compost_outlined,
  SuggestionKind.soil => Icons.landscape_outlined,
  SuggestionKind.water => Icons.water_drop_outlined,
  SuggestionKind.other => Icons.handyman_outlined,
};

/// Waiting days before picking and Kerala's ban, for the medicines in
/// [title].
class _MedicineNotes extends StatelessWidget {
  const _MedicineNotes({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final found = {for (final n in splitNames(title)) ?ppcProductFor(n)};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in found) ...[
          if (p.bannedInKerala)
            Text(
              '${p.name}: ${app.t('myadv.banned')}',
              key: const Key('myadv-banned'),
              style: TextStyle(
                color: context.ink(_red),
                fontWeight: FontWeight.w700,
              ),
            ),
          if (p.waitDays case final n?)
            Text(
              '${p.name}: ${app.t('ppc.wait').replaceAll('{n}', '$n')}'
              ' (Spices Board)',
              key: const Key('myadv-wait'),
              style: TextStyle(color: context.ink(_red)),
            ),
        ],
      ],
    );
  }
}

/// Card in Crop Doctor that leads to the planter's advisor.
class MyAdvisorCard extends StatefulWidget {
  const MyAdvisorCard({super.key});

  @override
  State<MyAdvisorCard> createState() => _MyAdvisorCardState();
}

class _MyAdvisorCardState extends State<MyAdvisorCard> {
  AdvisorLink? _link;
  int _open = 0;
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
    final me = app.profile;
    if (me == null) return;
    try {
      final link = await app.myAdvisor.link(me.id);
      final all = await app.myAdvisor.suggestions(me.id);
      if (!mounted) return;
      setState(() {
        _link = link;
        _open = all.where((s) => s.open).length;
      });
    } catch (_) {
      // Only a hint; the screen itself shows errors.
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final l = _link;
    return Card(
      color: _open == 0 ? null : _dueColor,
      child: ListTile(
        key: const Key('my-advisor-entry'),
        leading: Icon(Icons.support_agent, color: context.ink(_green)),
        title: Text(
          app.t('myadv.title'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          _open > 0
              ? app.t('myadv.openCount').replaceAll('{n}', '$_open')
              : l == null
              ? app.t('myadv.hint')
              : l.active
              ? l.advisorName
              : app.t('myadv.pending').replaceAll('{name}', l.advisorName),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const MyAdvisorScreen()),
          );
          if (mounted) await _load();
        },
      ),
    );
  }
}

typedef _MyAdvisorData = ({
  AdvisorLink? link,
  List<LinkAdvisor> advisors,
  List<FarmProfile> farms,
  List<Suggestion> suggestions,
});

/// The planter chooses the one permanent advisor, sees who sees what, stops
/// it, and reads the suggestions.
class MyAdvisorScreen extends StatefulWidget {
  const MyAdvisorScreen({super.key});

  @override
  State<MyAdvisorScreen> createState() => _MyAdvisorScreenState();
}

class _MyAdvisorScreenState extends State<MyAdvisorScreen>
    with LoadGuard<MyAdvisorScreen> {
  _MyAdvisorData? _data;
  LinkAdvisor? _advisor;
  bool _all = true;
  Set<String> _farmIds = {};
  bool _yield = false;

  /// Changing what the present advisor may see.
  bool _editing = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null) _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final me = app.profile!.id;
    final link = await app.myAdvisor.link(me);
    final data = (
      link: link,
      advisors: link == null
          ? await app.myAdvisor.advisors()
          : const <LinkAdvisor>[],
      farms: await app.farms.list(me),
      suggestions: await app.myAdvisor.suggestions(me),
    );
    if (!mounted) return;
    setState(() {
      _data = data;
      _editing = false;
      _all = link?.allFarms ?? true;
      _farmIds = {...?link?.farmIds};
      _yield = link?.shareYield ?? false;
      final free = data.advisors.where((a) => !a.full).toList();
      _advisor = link != null
          ? (id: link.advisorId, name: link.advisorName, full: false)
          : free.length == 1
          ? free.single
          : null;
    });
  });

  Future<void> _run(Future<void> Function(AppState app) work) async {
    setState(() => _busy = true);
    try {
      await work(AppScope.of(context));
      if (mounted) await _load();
    } catch (e) {
      if (mounted) _tell(context, _linkFailKey(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _run(
    (app) => app.myAdvisor.setAdvisor(
      app.profile!.id,
      _advisor!,
      allFarms: _all,
      farmIds: _all ? const [] : _farmIds.toList(),
      shareYield: _all && _yield,
    ),
  );

  Future<void> _stop(AdvisorLink l) async {
    final app = AppScope.of(context);
    final ok = await _confirm(
      context,
      app.t('myadv.stopQ').replaceAll('{name}', l.advisorName),
      yes: 'hist.stop',
    );
    if (ok && mounted) await _run((app) => app.myAdvisor.end(l.id));
  }

  Widget _scope(AppState app, List<FarmProfile> farms) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(app.t('myadv.what'), style: Theme.of(context).textTheme.titleMedium),
      _radio(
        context,
        'myadv-all',
        app.t('myadv.all'),
        app.t('myadv.allHint'),
        _all,
        () => setState(() => _all = true),
      ),
      if (farms.isNotEmpty)
        _radio(
          context,
          'myadv-some',
          app.t('myadv.some'),
          null,
          !_all,
          () => setState(() => _all = false),
        ),
      if (!_all)
        for (final f in farms)
          CheckboxListTile(
            key: Key('myadv-farm-${f.id}'),
            contentPadding: const EdgeInsets.only(left: 32),
            controlAffinity: ListTileControlAffinity.leading,
            value: _farmIds.contains(f.id),
            title: Text(f.label),
            onChanged: (v) => setState(
              () => v == true ? _farmIds.add(f.id!) : _farmIds.remove(f.id),
            ),
          ),
      if (_all)
        SwitchListTile(
          key: const Key('myadv-yield'),
          contentPadding: EdgeInsets.zero,
          value: _yield,
          title: Text(app.t('myadv.yield')),
          subtitle: Text(app.t('myadv.yieldHint')),
          onChanged: (v) => setState(() => _yield = v),
        ),
      const SizedBox(height: 8),
      Text(app.t('myadv.info'), style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      FilledButton(
        key: const Key('myadv-save'),
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: _green,
        ),
        onPressed: _busy || _advisor == null || (!_all && _farmIds.isEmpty)
            ? null
            : _save,
        child: Text(app.t(_editing ? 'hist.save' : 'myadv.ask')),
      ),
    ],
  );

  Widget _linkCard(AppState app, AdvisorLink l, List<FarmProfile> farms) {
    final scope = l.allFarms
        ? app.t('myadv.all')
        : l.farmIds
              .map((id) => _farmName(farms, id))
              .where((s) => s.isNotEmpty)
              .join(', ');
    return Card(
      key: const Key('myadv-link'),
      color: context.tint(Color(0xFFE8F1EA)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.advisorName, style: Theme.of(context).textTheme.titleMedium),
            Text(
              l.active
                  ? app.t('myadv.active')
                  : app.t('myadv.pending').replaceAll('{name}', l.advisorName),
              key: const Key('myadv-status'),
            ),
            const SizedBox(height: 4),
            Text('${app.t('myadv.sees')}: $scope'),
            if (l.shareYield) Text(app.t('myadv.yield')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton(
                  key: const Key('myadv-change'),
                  onPressed: _busy
                      ? null
                      : () => setState(() => _editing = !_editing),
                  child: Text(app.t('myadv.change')),
                ),
                TextButton(
                  key: const Key('myadv-stop'),
                  onPressed: _busy ? null : () => _stop(l),
                  child: Text(app.t('hist.stop')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = _data;
    final bold = Theme.of(context).textTheme.titleMedium;
    final link = d?.link;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('myadv.title'))),
      body: d == null
          ? loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (link != null) ...[
                    _linkCard(app, link, d.farms),
                    if (_editing) ...[
                      const SizedBox(height: 12),
                      _scope(app, d.farms),
                    ],
                  ] else ...[
                    Text(app.t('myadv.intro')),
                    const SizedBox(height: 16),
                    Text(app.t('myadv.who'), style: bold),
                    if (d.advisors.isEmpty) Text(app.t('hist.noAdvisor')),
                    for (final a in d.advisors)
                      _radio(
                        context,
                        'myadv-advisor-${a.id}',
                        a.name,
                        a.full ? app.t('myadv.err.advisor_full') : null,
                        _advisor?.id == a.id,
                        a.full ? null : () => setState(() => _advisor = a),
                      ),
                    const SizedBox(height: 12),
                    _scope(app, d.farms),
                  ],
                  if (link != null || d.suggestions.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(app.t('myadv.suggestions'), style: bold),
                    if (d.suggestions.isEmpty) Text(app.t('myadv.none')),
                    for (final s in _openFirst(d.suggestions))
                      _SuggestionTile(
                        suggestion: s,
                        place: _farmName(d.farms, s.farmId),
                        onTap: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => SuggestionScreen(
                                suggestion: s,
                                place: _farmName(d.farms, s.farmId),
                                linked: link?.active == true,
                              ),
                            ),
                          );
                          if (mounted) await _load();
                        },
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}

List<Suggestion> _openFirst(List<Suggestion> all) => [
  for (final s in all)
    if (s.open) s,
  for (final s in all)
    if (!s.open) s,
];

Widget _radio(
  BuildContext context,
  String key,
  String title,
  String? sub,
  bool selected,
  VoidCallback? onTap,
) => ListTile(
  key: Key(key),
  contentPadding: EdgeInsets.zero,
  enabled: onTap != null,
  leading: Icon(
    selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
    color: onTap == null ? null : context.ink(_green),
  ),
  title: Text(title),
  subtitle: sub == null || sub.isEmpty ? null : Text(sub),
  onTap: onTap,
);

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.suggestion,
    required this.onTap,
    this.place = '',
  });
  final Suggestion suggestion;
  final String place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = suggestion;
    return Card(
      color: s.open ? _dueColor : null,
      child: ListTile(
        key: Key('suggestion-${s.title}'),
        leading: Icon(_suggestionIcon(s.kind), color: context.ink(_green)),
        title: Text(
          s.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            if (s.dose.isNotEmpty) s.dose,
            if (place.isNotEmpty) place,
            if (s.open && s.dueOn != null)
              '${app.t('myadv.when')}: ${historyDate(app, s.dueOn!)}',
            [
              app.t('myadv.status.${s.status.name}'),
              if (s.outcome != null) app.t('hist.outcome.${s.outcome!.name}'),
              historyDate(app, s.answeredAt ?? s.createdAt),
            ].join(' · '),
          ].join('\n'),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// One suggestion with its questions and answers, for either side.
class SuggestionScreen extends StatefulWidget {
  const SuggestionScreen({
    super.key,
    required this.suggestion,
    this.place = '',
    this.asAdvisor = false,
    this.linked = true,
  });
  final Suggestion suggestion;

  /// Farm it is for.
  final String place;
  final bool asAdvisor;

  /// False after the planter stopped sharing: only to read.
  final bool linked;

  @override
  State<SuggestionScreen> createState() => _SuggestionScreenState();
}

class _SuggestionScreenState extends State<SuggestionScreen>
    with LoadGuard<SuggestionScreen> {
  late Suggestion _s = widget.suggestion;
  List<SuggestionMessage>? _messages;
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_messages == null) _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() => guard(() async {
    final repo = AppScope.of(context).myAdvisor;
    final m = await repo.messages(_s);
    final now = (await repo.suggestions(_s.ownerId))
        .where((x) => x.id == _s.id)
        .firstOrNull;
    if (!mounted) return;
    setState(() {
      _messages = m;
      _s = now ?? _s;
    });
  });

  Future<bool> _run(Future<void> Function(AppState app) work) async {
    setState(() => _busy = true);
    try {
      await work(AppScope.of(context));
      if (mounted) await _load();
      return true;
    } catch (e) {
      if (mounted) _tell(context, _linkFailKey(e));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Which history gets the entry; 'none' to only say it is done.
  Future<Object?> _where(AppState app) async {
    final all = await app.history.list(app.profile!.id);
    final named = all.where((h) => h.id == _s.historyId).firstOrNull;
    if (named != null) return named;
    if (all.isEmpty) return 'none';
    if (!mounted) return null;
    return showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                app.t('hist.pick'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final h in all)
                ListTile(
                  key: Key('myadv-in-${h.name}'),
                  leading: Icon(Icons.spa_outlined, color: context.ink(_green)),
                  title: Text(h.name),
                  onTap: () => Navigator.of(c).pop(h),
                ),
              ListTile(
                key: const Key('myadv-in-none'),
                leading: const Icon(Icons.block),
                title: Text(app.t('myadv.noHistory')),
                onTap: () => Navigator.of(c).pop('none'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _done() async {
    final app = AppScope.of(context);
    final Object? where;
    try {
      where = await _where(app);
    } catch (e) {
      if (mounted) _tell(context, _failKey(e));
      return;
    }
    if (where == null || !mounted) return;
    HistoryEntry? entry;
    if (where is CropHistory) {
      final h = where;
      final today = dayOnly(DateTime.now());
      entry = await Navigator.of(context).push<HistoryEntry>(
        MaterialPageRoute(
          builder: (_) => AddRecordScreen(
            history: h,
            today: today,
            initial: _s.toEntry(h.id, today),
          ),
        ),
      );
      if (entry == null || !mounted) return;
    }
    await _run((app) async {
      if (entry != null) await app.history.saveEntry(app.profile!.id, entry);
      await app.myAdvisor.answer(_s, done: true);
    });
  }

  Future<void> _decline() async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _DeclineDialog(),
    );
    if (note == null || !mounted) return;
    await _run((app) => app.myAdvisor.answer(_s, done: false, note: note));
  }

  Future<void> _say() async {
    final ok = await _run(
      (app) => app.myAdvisor.say(_s, _text.text, asAdvisor: widget.asAdvisor),
    );
    if (ok && mounted) setState(_text.clear);
  }

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = _s;
    final messages = _messages;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('myadv.suggestion'))),
      body: messages == null
          ? loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ChatView<SuggestionMessage>(
                    items: messages,
                    at: (m) => m.at,
                    mine: (m) => m.fromAdvisor == widget.asAdvisor,
                    content: (context, m) => Text(m.text),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    header: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_busy) const LinearProgressIndicator(),
                          Card(
                            color: context.tint(Color(0xFFE8F1EA)),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        _suggestionIcon(s.kind),
                                        color: context.ink(_green),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          s.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (s.dose.isNotEmpty)
                                    _line(app.t(_doseKey(s.kind)), s.dose),
                                  if (s.waterL != null)
                                    _line(
                                      app.t('hist.waterTotal'),
                                      shortNumber(s.waterL!),
                                    ),
                                  if (s.dueOn != null)
                                    _line(
                                      app.t('myadv.when'),
                                      historyDate(app, s.dueOn!),
                                    ),
                                  if (widget.place.isNotEmpty)
                                    _line(app.t('hist.farm'), widget.place),
                                  if (s.reason.isNotEmpty)
                                    _line(app.t('myadv.reason'), s.reason),
                                  if (s.kind == SuggestionKind.spray) ...[
                                    const SizedBox(height: 8),
                                    _MedicineNotes(title: s.title),
                                  ],
                                  const Divider(height: 24),
                                  Text(
                                    '${s.advisorName} · ${historyDate(app, s.createdAt)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  Text(
                                    [
                                      app.t('myadv.status.${s.status.name}'),
                                      if (s.outcome != null)
                                        app.t(
                                          'hist.outcome.${s.outcome!.name}',
                                        ),
                                    ].join(' · '),
                                    key: const Key('suggestion-status'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (s.open && !widget.asAdvisor) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              key: const Key('suggestion-done'),
                              style: FilledButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: _green,
                              ),
                              onPressed: _busy ? null : _done,
                              icon: const Icon(Icons.check),
                              label: Text(app.t('myadv.done')),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              key: const Key('suggestion-decline'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: _busy ? null : _decline,
                              child: Text(app.t('myadv.decline')),
                            ),
                          ],
                          if (s.open && widget.asAdvisor) ...[
                            const SizedBox(height: 8),
                            OutlinedButton(
                              key: const Key('suggestion-withdraw'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _run(
                                      (app) => app.myAdvisor.withdraw(s),
                                    ),
                              child: Text(app.t('myadv.withdraw')),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (widget.linked)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 8),
                          TextField(
                            key: const Key('suggestion-text'),
                            controller: _text,
                            minLines: 1,
                            maxLines: 5,
                            maxLength: 2000,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: app.t(
                                widget.asAdvisor ? 'adv.reply' : 'myadv.doubt',
                              ),
                              counterText: '',
                              suffixIcon: MicButton(
                                key: const Key('mic-suggestion'),
                                controller: _text,
                                onDone: () => setState(() {}),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            key: const Key('suggestion-say'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _busy || _text.text.trim().isEmpty
                                ? null
                                : _say,
                            icon: const Icon(Icons.send),
                            label: Text(app.t('myadv.sendText')),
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

/// Sprays and leaf feeds are mixed per litre, the rest given per plant.
String _doseKey(SuggestionKind k) =>
    k == SuggestionKind.spray ? 'hist.doseLitre' : 'hist.dosePlant';

class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog();

  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
  final _why = TextEditingController();

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('myadv.decline')),
      content: TextField(
        key: const Key('decline-why'),
        controller: _why,
        minLines: 1,
        maxLines: 4,
        maxLength: 1000,
        decoration: InputDecoration(
          labelText: app.t('myadv.why'),
          counterText: '',
          suffixIcon: MicButton(controller: _why),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(app.t('hist.cancel')),
        ),
        TextButton(
          key: const Key('decline-send'),
          onPressed: () => Navigator.of(context).pop(_why.text),
          child: Text(app.t('myadv.sendText')),
        ),
      ],
    );
  }
}

/// The advisor's planters: new questions to accept, then those with news.
class MyPlantersScreen extends StatefulWidget {
  const MyPlantersScreen({super.key});

  @override
  State<MyPlantersScreen> createState() => _MyPlantersScreenState();
}

class _MyPlantersScreenState extends State<MyPlantersScreen> {
  Future<List<LinkedPlanter>>? _all;

  void _load() {
    final app = AppScope.of(context);
    _all = app.myAdvisor.planters(app.profile!.id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _all ?? _load();
  }

  Future<void> _do(Future<void> Function(MyAdvisorRepository r) work) async {
    try {
      await work(AppScope.of(context).myAdvisor);
    } catch (e) {
      if (mounted) _tell(context, _linkFailKey(e));
    }
    if (mounted) setState(_load);
  }

  Widget _card(AppState app, LinkedPlanter p) {
    if (!p.active) {
      return Card(
        color: _dueColor,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                app.t('myadv.wants').replaceAll('{name}', p.name),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton(
                    key: Key('planter-accept-${p.ownerId}'),
                    style: FilledButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _green,
                      minimumSize: const Size(88, 44),
                    ),
                    onPressed: () => _do((r) => r.accept(p)),
                    child: Text(app.t('myadv.accept')),
                  ),
                  TextButton(
                    key: Key('planter-refuse-${p.ownerId}'),
                    onPressed: () => _do((r) => r.end(p.linkId)),
                    child: Text(app.t('hist.decline')),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      color: p.unseen > 0 ? _dueColor : null,
      child: ListTile(
        key: Key('planter-${p.ownerId}'),
        leading: Icon(Icons.person_outline, color: context.ink(_green)),
        title: Text(
          p.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            if (p.farms.isNotEmpty) p.farms.map((f) => f.label).join('\n'),
            if (p.unseen > 0)
              app.t('myadv.unseen').replaceAll('{n}', '${p.unseen}'),
          ].join('\n'),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => PlanterScreen(planter: p)),
          );
          if (mounted) setState(_load);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('myadv.planters'))),
      body: FutureLoad<List<LinkedPlanter>>(
        future: _all!,
        onRetry: () => setState(_load),
        builder: (context, list) => list.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    app.t('myadv.noPlanters'),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [for (final p in list) _card(app, p)],
              ),
      ),
    );
  }
}

typedef _PlanterData = ({
  List<SharedHistory> histories,
  List<Suggestion> suggestions,
  List<SoilTest> soil,
  List<MonthYield> yields,
  List<AdvisoryCase> cases,
});

/// Everything one planter shares, for the advisor.
class PlanterScreen extends StatefulWidget {
  const PlanterScreen({super.key, required this.planter});
  final LinkedPlanter planter;

  @override
  State<PlanterScreen> createState() => _PlanterScreenState();
}

class _PlanterScreenState extends State<PlanterScreen>
    with LoadGuard<PlanterScreen> {
  _PlanterData? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null) _load(first: true);
  }

  Future<void> _load({bool first = false}) => guard(() async {
    final app = AppScope.of(context);
    final p = widget.planter;
    final (histories, suggestions, soil, yields, cases) = await (
      app.historyShare.sharedWith(app.profile!.id),
      app.myAdvisor.suggestions(p.ownerId),
      app.soil.list(p.ownerId),
      app.myAdvisor.yields(p),
      app.advisory.myCases(p.ownerId),
    ).wait;
    if (!mounted) return;
    setState(
      () => _data = (
        histories: [
          for (final h in histories)
            if (h.ownerId == p.ownerId) h,
        ],
        suggestions: suggestions,
        soil: soil,
        yields: yields,
        cases: cases,
      ),
    );
    if (first) app.myAdvisor.seen(p).ignore();
  });

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => screen));
    if (mounted) await _load();
  }

  Future<void> _end() async {
    final app = AppScope.of(context);
    final p = widget.planter;
    if (!await _confirm(
          context,
          app.t('myadv.endQ').replaceAll('{name}', p.name),
          yes: 'hist.stop',
        ) ||
        !mounted) {
      return;
    }
    try {
      await app.myAdvisor.end(p.linkId);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) _tell(context, _linkFailKey(e));
    }
  }

  String _farm(String? id) =>
      widget.planter.farms.where((f) => f.id == id).firstOrNull?.label ?? '';

  List<Widget> _section(String title, List<Widget> rows) => rows.isEmpty
      ? const []
      : [
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...rows,
        ];

  Widget _soilCard(AppState app, SoilTest t) => Card(
    child: ListTile(
      leading: Icon(Icons.landscape_outlined, color: context.ink(_green)),
      title: Text(
        '${app.t('soil.ph')}: ${t.ph}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          if (_farm(t.farmId) case final f when f.isNotEmpty) f,
          historyDate(app, t.testedOn),
          for (final (k, v) in [
            ('oc', t.organicCarbon),
            ('p', t.phosphorus),
            ('k', t.potassium),
          ])
            if (v != null) '${app.t('soil.$k')}: ${shortNumber(v)}',
        ].join('\n'),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = widget.planter;
    final d = _data;
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<String>(
            key: const Key('planter-menu'),
            onSelected: (_) => _end(),
            itemBuilder: (_) => [
              PopupMenuItem(
                key: const Key('planter-end'),
                value: 'end',
                child: Text(app.t('myadv.end')),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: d == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('planter-suggest'),
              onPressed: () => _open(
                SuggestionFormScreen(planter: p, histories: d.histories),
              ),
              icon: const Icon(Icons.add_comment_outlined),
              label: Text(app.t('myadv.write')),
            ),
      body: d == null
          ? loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  for (final f in p.farms)
                    Card(
                      color: context.tint(Color(0xFFE8F1EA)),
                      child: ListTile(
                        leading: const Icon(Icons.home_work_outlined),
                        title: Text(f.label),
                        subtitle: Text(
                          [
                            if (f.acres != null && f.acres! > 0)
                              app
                                  .t('hist.acres')
                                  .replaceAll('{n}', shortNumber(f.acres!)),
                            if (f.plants != null)
                              app
                                  .t('hist.plants')
                                  .replaceAll('{n}', '${f.plants}'),
                          ].join(' · '),
                        ),
                      ),
                    ),
                  ..._section(app.t('myadv.suggestions'), [
                    for (final s in _openFirst(d.suggestions))
                      _SuggestionTile(
                        suggestion: s,
                        place: _farm(s.farmId),
                        onTap: () => _open(
                          SuggestionScreen(
                            suggestion: s,
                            place: _farm(s.farmId),
                            asAdvisor: true,
                          ),
                        ),
                      ),
                  ]),
                  ..._section(app.t('hist.screenTitle'), [
                    if (d.histories.isEmpty) Text(app.t('myadv.noRecords')),
                    for (final h in d.histories)
                      Card(
                        child: ListTile(
                          key: Key('planter-history-${h.history.name}'),
                          leading: Icon(
                            Icons.timeline,
                            color: context.ink(_green),
                          ),
                          title: Text(h.history.name),
                          subtitle: h.farmLabel.isEmpty
                              ? null
                              : Text(h.farmLabel),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              _open(SharedHistoryScreen(shared: h, planter: p)),
                        ),
                      ),
                  ]),
                  ..._section(app.t('soil.title'), [
                    for (final t in d.soil) _soilCard(app, t),
                  ]),
                  ..._section(app.t('myadv.yield'), [
                    for (final y in d.yields)
                      ListTile(
                        dense: true,
                        title: Text(
                          '${app.t('month.${y.month.month}')} ${y.month.year}',
                        ),
                        subtitle: Text(
                          [
                            if (y.greenKg != null)
                              '${app.t('myadv.green')}: ${shortNumber(y.greenKg!)}',
                            if (y.dryKg != null)
                              '${app.t('myadv.dry')}: ${shortNumber(y.dryKg!)}',
                          ].join('\n'),
                        ),
                      ),
                  ]),
                  ..._section(app.t('myadv.questions'), [
                    for (final c in d.cases)
                      Card(
                        child: ListTile(
                          leading: c.photos.isEmpty
                              ? Icon(
                                  Icons.help_outline,
                                  color: context.ink(_green),
                                )
                              : LotPhotoView(photo: c.photos.first, size: 48),
                          title: Text(c.note.isEmpty ? '—' : c.note),
                          subtitle: Text(
                            [
                              historyDate(app, c.createdAt),
                              if (c.reply != null) '↳ ${c.reply}',
                            ].join('\n'),
                          ),
                        ),
                      ),
                  ]),
                ],
              ),
            ),
    );
  }
}

/// The advisor writes what to do, how much, when and why.
class SuggestionFormScreen extends StatefulWidget {
  const SuggestionFormScreen({
    super.key,
    required this.planter,
    this.histories = const [],
    this.history,
  });
  final LinkedPlanter planter;
  final List<SharedHistory> histories;

  /// Chosen first when opened from one history.
  final CropHistory? history;

  @override
  State<SuggestionFormScreen> createState() => _SuggestionFormScreenState();
}

class _SuggestionFormScreenState extends State<SuggestionFormScreen> {
  SuggestionKind _kind = SuggestionKind.spray;
  final _title = TextEditingController();
  final _dose = TextEditingController();
  final _water = TextEditingController();
  final _why = TextEditingController();
  late String? _place = widget.history != null
      ? 'h:${widget.history!.id}'
      : widget.planter.farms.length == 1
      ? 'f:${widget.planter.farms.single.id}'
      : null;
  DateTime? _due;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_title, _dose, _water, _why]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final p = widget.planter;
    final place = _place;
    final historyId = place?.startsWith('h:') == true
        ? place!.substring(2)
        : null;
    final water = parseNumber(_water.text);
    setState(() => _busy = true);
    try {
      await app.myAdvisor.send(
        Suggestion(
          id: newUuid(),
          ownerId: p.ownerId,
          advisorId: me.id,
          advisorName: me.name,
          kind: _kind,
          title: _title.text.trim(),
          createdAt: DateTime.now(),
          historyId: historyId,
          farmId: historyId != null
              ? _histories.firstWhere((h) => h.id == historyId).farmId
              : place?.substring(2),
          dose: _hasDose ? _dose.text.trim() : '',
          waterL: _hasWater && water != null && water >= 0.1 ? water : null,
          dueOn: _due,
          reason: _why.text.trim(),
        ),
      );
      if (!mounted) return;
      _tell(context, 'adv.sent');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) _tell(context, _linkFailKey(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<CropHistory> get _histories {
    final h = widget.history;
    return [
      ?h,
      for (final s in widget.histories)
        if (s.history.id != h?.id) s.history,
    ];
  }

  bool get _hasDose =>
      _kind != SuggestionKind.water && _kind != SuggestionKind.other;
  bool get _hasWater =>
      _kind == SuggestionKind.spray || _kind == SuggestionKind.water;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final today = dayOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: Text(widget.planter.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            app.t('myadv.doWhat'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final k in SuggestionKind.values)
                ChoiceChip(
                  key: Key('suggest-${k.name}'),
                  avatar: Icon(_suggestionIcon(k), size: 18),
                  label: Text(app.t('myadv.kind.${k.name}')),
                  selected: _kind == k,
                  onSelected: (_) => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('suggest-title'),
            controller: _title,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: app.t('myadv.name.${_kind.name}'),
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (_kind == SuggestionKind.spray) _MedicineNotes(title: _title.text),
          if (_hasDose) ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('suggest-dose'),
              controller: _dose,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: app.t(_doseKey(_kind)),
                hintText: _kind == SuggestionKind.spray ? '2 ml' : '100 g',
                counterText: '',
              ),
            ),
          ],
          if (_hasWater) ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('suggest-water'),
              controller: _water,
              maxLength: 9,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: app.t('hist.waterTotal'),
                helperText: app.t('hist.barrelHint'),
                counterText: '',
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('suggest-place'),
            isExpanded: true,
            initialValue: _place,
            decoration: InputDecoration(labelText: app.t('myadv.where')),
            hint: Text(app.t('myadv.anywhere')),
            items: [
              for (final f in widget.planter.farms)
                DropdownMenuItem(
                  value: 'f:${f.id}',
                  child: Text(f.label, overflow: TextOverflow.ellipsis),
                ),
              for (final h in _histories)
                DropdownMenuItem(
                  value: 'h:${h.id}',
                  child: Text(h.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _place = v),
          ),
          ListTile(
            key: const Key('suggest-due'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(
              _due == null
                  ? app.t('myadv.whenPick')
                  : '${app.t('myadv.when')}: ${historyDate(app, _due!)}',
            ),
            subtitle: Text(app.t('myadv.whenHint')),
            trailing: _due == null
                ? null
                : IconButton(
                    onPressed: () => setState(() => _due = null),
                    icon: const Icon(Icons.close),
                  ),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _due ?? today,
                firstDate: today,
                lastDate: DateTime(today.year + 1, today.month, today.day),
              );
              if (d != null) setState(() => _due = dayOnly(d));
            },
          ),
          TextField(
            key: const Key('suggest-why'),
            controller: _why,
            minLines: 2,
            maxLines: 6,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: app.t('myadv.reason'),
              counterText: '',
              suffixIcon: MicButton(
                key: const Key('mic-suggest'),
                controller: _why,
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('suggest-send'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _green,
            ),
            onPressed: _busy || _title.text.trim().isEmpty ? null : _send,
            icon: const Icon(Icons.send),
            label: Text(app.t('myadv.send')),
          ),
        ],
      ),
    );
  }
}
