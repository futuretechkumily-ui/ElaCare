import '../common/voice_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../../history/crop_history.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../../worksheet/worksheet.dart';
import '../history/treatment_fields.dart';
import 'sheet_report_screen.dart';
import 'worker_accounts_screen.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);
const _red = Color(0xFFB3261E);
const _amber = Color(0xFF8A5A00);

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

String _kg(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

IconData _icon(WorkType t) => switch (t) {
  WorkType.picking => Icons.shopping_basket_outlined,
  WorkType.spraying => Icons.sanitizer_outlined,
  WorkType.soilWork => Icons.agriculture_outlined,
  WorkType.other => Icons.handyman_outlined,
};

/// Daily work sheet: attendance, weekly days and wages, picking weight,
/// sprays with a reminder from the spray date, soil work reminder.
class WorksheetScreen extends StatefulWidget {
  const WorksheetScreen({super.key, this.today});

  /// For tests.
  final DateTime? today;

  @override
  State<WorksheetScreen> createState() => _WorksheetScreenState();
}

class _WorksheetScreenState extends State<WorksheetScreen> {
  List<WorkDay>? _all;
  late final DateTime _today = dayOnly(widget.today ?? DateTime.now());
  late DateTime _week = weekStart(_today);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_all == null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final all = await app.worksheet.list(app.profile!.id);
    if (mounted) setState(() => _all = all);
  }

  Future<List<String>> _knownWorkers() async {
    final app = AppScope.of(context);
    final names = <String>[];
    for (final e in _all ?? const <WorkDay>[]) {
      for (final n in e.workers) {
        if (!names.contains(n)) names.add(n);
      }
    }
    try {
      final farm = await app.workforce.farmOf(app.profile!.id);
      if (farm != null) {
        for (final w in await app.workforce.workers(farm)) {
          if (!names.contains(w.name)) names.add(w.name);
        }
      }
    } catch (_) {
      // Offline or no farm: the names from the sheet are enough.
    }
    return names;
  }

  Future<void> _add() => _openForm();

  Future<void> _edit(WorkDay e) => _openForm(initial: e);

  Future<void> _openForm({WorkDay? initial}) async {
    final app = AppScope.of(context);
    final known = await _knownWorkers();
    List<String> bought = const [];
    try {
      bought = recentPurchases(
        await app.inputs.myBookings(app.profile!.id),
        _today,
      );
    } catch (_) {}
    // Plants whose history this work can also be written in.
    List<CropHistory> histories = const [];
    List<HistoryEntry> links = const [];
    try {
      histories = await app.history.list(app.profile!.id);
      if (initial != null && histories.isNotEmpty) {
        links = await app.history.forWorkDay(app.profile!.id, initial.id);
      }
    } catch (_) {
      histories = const []; // No signal: the sheet still works without them.
    }
    if (!mounted) return;
    final lastWage = (_all ?? const <WorkDay>[])
        .map((e) => e.wage)
        .firstWhere((w) => w > 0, orElse: () => 700);
    final form = await Navigator.of(context).push<_FormResult>(
      MaterialPageRoute(
        builder: (_) => AppScope(
          state: app,
          child: _WorkForm(
            today: _today,
            knownWorkers: known,
            bought: bought,
            wage: lastWage,
            initial: initial,
            histories: histories,
            links: links,
          ),
        ),
      ),
    );
    if (form == null) return;
    final String id;
    if (initial == null) {
      id = await app.worksheet.add(app.profile!.id, form.entry);
    } else {
      id = initial.id;
      await app.worksheet.update(app.profile!.id, form.entry.withId(id));
    }
    if (histories.isNotEmpty) {
      try {
        await _saveLinks(app, form, id, links);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(app.t('hist.sheetLinkFail'))));
        }
      }
    }
    await _load();
  }

  /// Writes the sheet line into the chosen histories and takes it out of
  /// those no longer chosen.
  Future<void> _saveLinks(
    AppState app,
    _FormResult form,
    String workDayId,
    List<HistoryEntry> old,
  ) async {
    final me = app.profile!.id;
    final w = form.entry;
    for (final e in old) {
      if (!form.histories.contains(e.historyId)) {
        await app.history.deleteEntry(me, e);
      }
    }
    for (final h in form.histories) {
      final before = old.where((e) => e.historyId == h).firstOrNull;
      await app.history.saveEntry(
        me,
        HistoryEntry(
          id: before?.id ?? newUuid(),
          historyId: h,
          day: w.day,
          kind: w.type == WorkType.spraying
              ? HistoryEntryKind.spray
              : w.products.isNotEmpty
              ? HistoryEntryKind.fertilizer
              : HistoryEntryKind.note,
          title: w.products.isEmpty
              ? app.t('work.${w.type.name}')
              : w.products.join(', '),
          quantity: form.quantity,
          waterL: form.waterL,
          plants: form.plants,
          method: w.type == WorkType.soilWork && w.products.isNotEmpty
              ? form.method
              : null,
          note: w.note,
          workDayId: workDayId,
        ),
      );
    }
  }

  Future<void> _confirmDelete(WorkDay e) async {
    final app = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.t('sheet.deleteQ')),
        content: Text(
          '${app.t('work.${e.type.name}')} · ${_date(e.day)}\n'
          '${app.t('sheet.deleteNote')}',
        ),
        actions: [
          TextButton(
            key: const Key('delete-no'),
            onPressed: () => Navigator.pop(c, false),
            child: Text(app.t('sheet.keep')),
          ),
          FilledButton(
            key: const Key('delete-yes'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xFF9B2C2C),
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(app.t('sheet.deleteYes')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await app.worksheet.delete(e.id);
    await _load();
  }

  Future<void> _openPeople(List<WorkDay> all) async {
    final app = AppScope.of(context);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppScope(
          state: app,
          child: WorkerAccountsScreen(all: all, today: _today),
        ),
      ),
    );
  }

  void _openReport(List<WorkDay> all, SheetPeriod p) {
    final app = AppScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppScope(
          state: app,
          child: SheetReportScreen(all: all, today: _today, period: p),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final all = _all;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('sheet.title')),
        actions: [
          if (all != null)
            IconButton(
              key: const Key('sheet-people'),
              tooltip: app.t('sheet.accounts'),
              icon: const Icon(Icons.people_alt_outlined),
              onPressed: () => _openPeople(all),
            ),
          if (all != null)
            IconButton(
              key: const Key('sheet-report-icon'),
              tooltip: app.t('sheet.report'),
              icon: const Icon(Icons.bar_chart),
              onPressed: () => _openReport(all, SheetPeriod.month),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('sheet-add'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(app.t('sheet.add')),
      ),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Card(
                  key: const Key('sheet-private'),
                  color: context.tint(Color(0xFFEFF5F1)),
                  child: ListTile(
                    leading: Icon(
                      Icons.lock_outline,
                      color: context.ink(_green),
                    ),
                    title: Text(app.t('sheet.private')),
                  ),
                ),
                ..._reminders(app, all),
                const SizedBox(height: 8),
                _weekCard(app, all),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final p in SheetPeriod.values)
                      OutlinedButton.icon(
                        key: Key('sheet-report-${p.name}'),
                        icon: const Icon(Icons.bar_chart, size: 18),
                        label: Text(app.t('sheet.report.${p.name}')),
                        onPressed: () => _openReport(all, p),
                      ),
                    FilledButton.tonalIcon(
                      key: const Key('sheet-accounts'),
                      icon: const Icon(Icons.people_alt_outlined, size: 18),
                      label: Text(app.t('sheet.accounts')),
                      onPressed: () => _openPeople(all),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  app.t('sheet.history'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                if (all.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(app.t('sheet.empty')),
                  ),
                for (final e in all) _entryCard(app, e),
              ],
            ),
    );
  }

  List<Widget> _reminders(AppState app, List<WorkDay> all) {
    final list = reminders(all, _today);
    final wait = pickingWait(all, _today);
    if (list.isEmpty && wait == null) return const [];
    return [
      const SizedBox(height: 8),
      Text(
        app.t('sheet.reminders'),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      if (wait != null)
        Card(
          key: const Key('safe-pick'),
          color: context.tint(Color(0xFFFDECEA)),
          child: ListTile(
            leading: Icon(
              Icons.do_not_touch_outlined,
              color: context.ink(_red),
            ),
            title: Text(
              app.t('ppc.notYet'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.ink(_red),
              ),
            ),
            subtitle: Text(
              [
                app
                    .t('ppc.safePick')
                    .replaceAll('{date}', _date(wait.safeFrom)),
                '${_date(wait.spray.day)}: ${wait.spray.products.join(', ')}',
              ].join('\n'),
            ),
          ),
        ),
      for (final r in list)
        Card(
          key: Key('reminder-${r.from.type.name}'),
          color: r.daysLeft <= 0
              ? context.tint(Color(0xFFFDECEA))
              : r.daysLeft <= 3
              ? context.tint(Color(0xFFFFF4E0))
              : null,
          child: ListTile(
            leading: Icon(
              _icon(r.from.type),
              color: r.daysLeft <= 0 ? context.ink(_red) : context.ink(_amber),
            ),
            title: Text(
              '${app.t(switch (r.from.type) {
                WorkType.spraying => 'sheet.nextSpray',
                WorkType.soilWork => 'sheet.nextSoil',
                _ => 'sheet.nextOther',
              })}: ${_date(r.due)}',
            ),
            subtitle: Text(
              [
                '${app.t('sheet.lastDone')}: ${_date(r.from.day)}',
                if (r.from.products.isNotEmpty) r.from.products.join(', '),
              ].join('\n'),
            ),
            trailing: Text(
              r.daysLeft == 0
                  ? app.t('sheet.dueToday')
                  : r.daysLeft > 0
                  ? app.t('sheet.dueIn').replaceAll('{n}', '${r.daysLeft}')
                  : app.t('sheet.overdue').replaceAll('{n}', '${-r.daysLeft}'),
              key: Key('reminder-${r.from.type.name}-left'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: r.daysLeft <= 0
                    ? context.ink(_red)
                    : context.ink(_amber),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _weekCard(AppState app, List<WorkDay> all) {
    final rows = weekSummary(all, _week);
    final total = rows.fold<double>(0, (a, r) => a + r.wages);
    final end = _week.add(const Duration(days: 6));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('week-prev'),
                  onPressed: () => setState(
                    () => _week = _week.subtract(const Duration(days: 7)),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        app.t('sheet.week'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${_date(_week)} – ${_date(end)}',
                        key: const Key('week-label'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('week-next'),
                  onPressed: () => setState(
                    () => _week = _week.add(const Duration(days: 7)),
                  ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(app.t('sheet.noWeek')),
              ),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(r.name)),
                    Text(
                      app.t('sheet.days').replaceAll('{n}', '${r.days}'),
                      key: Key('week-days-${r.name}'),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 80,
                      child: Text(formatInr(r.wages), textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
            if (rows.isNotEmpty) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        app.t('sheet.weekWages'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      formatInr(total),
                      key: const Key('week-total'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _entryCard(AppState app, WorkDay e) {
    final lines = <String>[
      '${e.workers.length} × ${formatInr(e.wage)} = ${formatInr(e.labourCost)}',
      if (e.greenKg != null)
        '${_kg(e.greenKg!)} kg'
            '${e.dryKg != null ? ' → ${_kg(e.dryKg!)} kg' : ''}'
            '${e.kgPerWorker != null ? ' · ${app.t('sheet.avg')} ${_kg(e.kgPerWorker!)} kg' : ''}',
      if (e.products.isNotEmpty) e.products.join(', '),
      if (e.note.isNotEmpty) e.note,
    ];
    return Card(
      key: Key('entry-${e.id}'),
      child: ListTile(
        leading: Icon(_icon(e.type), color: context.ink(_green)),
        title: Text('${app.t('work.${e.type.name}')} · ${_date(e.day)}'),
        subtitle: Text(lines.join('\n')),
        isThreeLine: lines.length > 1,
        onTap: () => _edit(e),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: Key('edit-${e.id}'),
              tooltip: app.t('sheet.edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(e),
            ),
            IconButton(
              key: Key('delete-${e.id}'),
              tooltip: app.t('sheet.deleteYes'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(e),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the form gives back: the sheet line and the histories to write it in.
class _FormResult {
  const _FormResult(
    this.entry,
    this.histories, {
    this.quantity = '',
    this.waterL,
    this.plants,
    this.method,
  });
  final WorkDay entry;
  final Set<String> histories;
  final String quantity;
  final double? waterL;
  final int? plants;
  final GiveMethod? method;
}

class _WorkForm extends StatefulWidget {
  const _WorkForm({
    required this.today,
    required this.knownWorkers,
    required this.bought,
    required this.wage,
    this.initial,
    this.histories = const [],
    this.links = const [],
  });
  final DateTime today;
  final List<String> knownWorkers;
  final List<String> bought;
  final double wage;

  /// Entry being edited; null for a new one.
  final WorkDay? initial;
  final List<CropHistory> histories;

  /// History entries already written from [initial].
  final List<HistoryEntry> links;

  @override
  State<_WorkForm> createState() => _WorkFormState();
}

class _WorkFormState extends State<_WorkForm> {
  late WorkType _type = widget.initial?.type ?? WorkType.picking;
  late DateTime _day = widget.initial?.day ?? widget.today;
  late final List<String> _names = [
    ...widget.knownWorkers,
    for (final n in widget.initial?.workers ?? const <String>[])
      if (!widget.knownWorkers.contains(n)) n,
  ];
  late final Set<String> _present = {...?widget.initial?.workers};
  late final Set<String> _products = {
    ...(widget.initial == null ? widget.bought : widget.initial!.products),
  };
  late final List<String> _productList = [
    ...widget.bought,
    if (widget.initial?.type == WorkType.spraying)
      for (final p in widget.initial!.products)
        if (!widget.bought.contains(p)) p,
  ];
  late final _wage = TextEditingController(
    text: _kg(widget.initial?.wage ?? widget.wage),
  );
  late final _green = TextEditingController(
    text: widget.initial?.greenKg == null ? '' : _kg(widget.initial!.greenKg!),
  );
  late final _dry = TextEditingController(
    text: widget.initial?.dryKg == null ? '' : _kg(widget.initial!.dryKg!),
  );
  final _newWorker = TextEditingController();
  final _newPhone = TextEditingController();
  final _otherProduct = TextEditingController();
  late final _fertilizer = TextEditingController(
    text: widget.initial?.type == WorkType.soilWork
        ? widget.initial!.products.join(', ')
        : '',
  );
  late final _treatment = TreatmentInput(
    quantity: widget.links.firstOrNull?.quantity ?? '',
    waterL: widget.links.firstOrNull?.waterL,
    plants: widget.links.firstOrNull?.plants,
    method: widget.links.firstOrNull?.method,
    names: [
      for (final (i, p) in (widget.initial?.products ?? const []).indexed)
        (slot: widget.initial!.type == WorkType.spraying ? p : i, name: p),
    ],
  );

  /// Histories to write this work in. With only one history, or all on one
  /// farm, a new line is written there unless switched off.
  late final Set<String> _histories = {
    if (widget.initial != null)
      for (final e in widget.links) e.historyId
    else if (widget.histories.map((h) => h.farmId).toSet() case final farms
        when widget.histories.length == 1 ||
            (farms.length == 1 && farms.single != null))
      for (final h in widget.histories) h.id,
  };
  late final _note = TextEditingController(text: widget.initial?.note ?? '');
  late final _remind = TextEditingController(
    text: widget.initial == null
        ? '${defaultRemindDays(_type) ?? ''}'
        : '${widget.initial!.remindDays ?? ''}',
  );

  @override
  void dispose() {
    for (final c in [
      _wage,
      _green,
      _dry,
      _newWorker,
      _newPhone,
      _otherProduct,
      _fertilizer,
      _note,
      _remind,
    ]) {
      c.dispose();
    }
    _treatment.dispose();
    super.dispose();
  }

  /// Picking and other work are not part of a plant's treatment.
  bool get _linkable =>
      _type == WorkType.spraying || _type == WorkType.soilWork;

  void _setType(WorkType t) => setState(() {
    _type = t;
    _remind.text = '${defaultRemindDays(t) ?? ''}';
  });

  void _addWorker() {
    final n = _newWorker.text.trim();
    if (n.isEmpty) return;
    final phone = _newPhone.text.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.length >= 10) {
      final app = AppScope.of(context);
      // Saved at once so the worker's statement can go to this number.
      app.worksheet
          .savePerson(app.profile!.id, SheetPerson(name: n, phone: phone))
          .catchError((_) {});
    }
    setState(() {
      if (!_names.contains(n)) _names.add(n);
      _present.add(n);
      _newWorker.clear();
      _newPhone.clear();
    });
  }

  /// Medicines or fertilisers of this work, in the order of [_build].
  /// The slot keeps a dose with its medicine when another box is ticked.
  List<Treated> get _treated => switch (_type) {
    WorkType.spraying => [
      for (final p in _productList)
        if (_products.contains(p)) (slot: p, name: p),
      ...treatedNames(_otherProduct.text),
    ],
    WorkType.soilWork => treatedNames(_fertilizer.text),
    _ => const [],
  };

  WorkDay? _build() {
    if (_present.isEmpty) return null;
    final green = _type == WorkType.picking ? parseNumber(_green.text) : null;
    return WorkDay(
      id: '',
      day: _day,
      type: _type,
      workers: [
        for (final n in _names)
          if (_present.contains(n)) n,
      ],
      wage: parseNumber(_wage.text) ?? 0,
      greenKg: green,
      dryKg: _type == WorkType.picking ? parseNumber(_dry.text) : null,
      products: [for (final t in _treated) t.name],
      remindDays: int.tryParse(_remind.text.trim()),
      note: _note.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final draft = _build();
    final avg = draft?.kgPerWorker;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t(widget.initial == null ? 'sheet.add' : 'sheet.edit')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final t in WorkType.values)
                ChoiceChip(
                  key: Key('type-${t.name}'),
                  avatar: Icon(_icon(t), size: 18),
                  label: Text(app.t('work.${t.name}')),
                  selected: _type == t,
                  onSelected: (_) => _setType(t),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ListTile(
            key: const Key('sheet-date'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text('${app.t('sheet.date')}: ${_date(_day)}'),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _day,
                firstDate: widget.today.subtract(const Duration(days: 365)),
                lastDate: widget.today,
              );
              if (d != null) setState(() => _day = d);
            },
          ),
          Text(
            app.t('sheet.workers'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            children: [
              for (final n in _names)
                FilterChip(
                  key: Key('worker-$n'),
                  label: Text(n),
                  selected: _present.contains(n),
                  onSelected: (v) =>
                      setState(() => v ? _present.add(n) : _present.remove(n)),
                ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  key: const Key('new-worker'),
                  controller: _newWorker,
                  decoration: InputDecoration(
                    labelText: app.t('sheet.addWorker'),
                  ),
                  onSubmitted: (_) => _addWorker(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  key: const Key('new-worker-phone'),
                  controller: _newPhone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: app.t('sheet.phoneOpt'),
                  ),
                  onSubmitted: (_) => _addWorker(),
                ),
              ),
              IconButton(
                key: const Key('add-worker'),
                onPressed: _addWorker,
                icon: const Icon(Icons.person_add_alt),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('sheet-wage'),
            controller: _wage,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: app.t('sheet.wage')),
            onChanged: (_) => setState(() {}),
          ),
          if (draft != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${app.t('sheet.labour')}: ${draft.workers.length} × '
                '${formatInr(draft.wage)} = ${formatInr(draft.labourCost)}',
                key: const Key('form-labour'),
              ),
            ),
          if (_type == WorkType.picking) ...[
            TextField(
              key: const Key('sheet-green'),
              controller: _green,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: app.t('sheet.greenKg')),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('sheet-dry'),
              controller: _dry,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: app.t('sheet.dryKg')),
            ),
            if (avg != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${app.t('sheet.avg')}: ${_kg(draft!.greenKg!)} kg ÷ '
                  '${draft.workers.length} = ${_kg(avg)} kg',
                  key: const Key('form-avg'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
          ],
          if (_type == WorkType.spraying) ...[
            const SizedBox(height: 12),
            Text(
              app.t('sheet.bought'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (_productList.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(app.t('sheet.noBought')),
              ),
            for (var i = 0; i < _productList.length; i++)
              CheckboxListTile(
                key: Key('product-$i'),
                contentPadding: EdgeInsets.zero,
                value: _products.contains(_productList[i]),
                title: Text(_productList[i]),
                onChanged: (v) => setState(
                  () => v == true
                      ? _products.add(_productList[i])
                      : _products.remove(_productList[i]),
                ),
              ),
            TextField(
              key: const Key('sheet-other-product'),
              controller: _otherProduct,
              decoration: InputDecoration(
                labelText: app.t('sheet.otherProduct'),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (_type == WorkType.soilWork)
            TextField(
              key: const Key('sheet-fertilizer'),
              controller: _fertilizer,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: app.t('sheet.fertilizer'),
                counterText: '',
              ),
              onChanged: (_) => setState(() {}),
            ),
          if (_linkable && widget.histories.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              app.t('hist.sheetLink'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: [
                for (final h in widget.histories)
                  FilterChip(
                    key: Key('sheet-history-${h.name}'),
                    label: Text(h.name),
                    selected: _histories.contains(h.id),
                    onSelected: (v) => setState(
                      () => v ? _histories.add(h.id) : _histories.remove(h.id),
                    ),
                  ),
              ],
            ),
            if (_histories.isNotEmpty) ...[
              const SizedBox(height: 8),
              TreatmentFields(
                input: _treatment,
                kind: _type == WorkType.spraying
                    ? HistoryEntryKind.spray
                    : HistoryEntryKind.fertilizer,
                names: _treated,
                onChanged: () => setState(() {}),
              ),
            ] else
              Text(
                app.t('hist.sheetPick'),
                key: const Key('sheet-pick-history'),
                style: TextStyle(color: context.ink(_amber)),
              ),
            const SizedBox(height: 12),
          ],
          if (_type == WorkType.spraying || _type == WorkType.soilWork) ...[
            TextField(
              key: const Key('sheet-remind'),
              controller: _remind,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: app.t('sheet.remind')),
            ),
            if (_type == WorkType.spraying)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  app.t('sheet.remindNote'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
          TextField(
            key: const Key('sheet-note'),
            controller: _note,
            decoration: InputDecoration(
              labelText: app.t('sheet.note'),
              suffixIcon: MicButton(
                key: const Key('mic-sheet-note'),
                controller: _note,
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('sheet-save'),
            onPressed: draft == null
                ? null
                : () => Navigator.of(context).pop(
                    _FormResult(
                      // Built again: [draft] misses text typed since the
                      // last redraw (note, medicine, dry kg).
                      _build()!,
                      _linkable ? _histories : const {},
                      quantity: _treatment.quantity(_treated),
                      waterL: _treatment.waterL,
                      plants: _treatment.plantCount,
                      method: _treatment.method ?? GiveMethod.soil,
                    ),
                  ),
            child: Text(app.t('sheet.save')),
          ),
        ],
      ),
    );
  }
}
