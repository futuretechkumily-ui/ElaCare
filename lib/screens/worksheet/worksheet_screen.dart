import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../../util/format.dart';
import '../../worksheet/worksheet.dart';
import 'sheet_report_screen.dart';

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

  Future<void> _add() async {
    final app = AppScope.of(context);
    final known = await _knownWorkers();
    List<String> bought = const [];
    try {
      bought = recentPurchases(
        await app.inputs.myBookings(app.profile!.id),
        _today,
      );
    } catch (_) {}
    if (!mounted) return;
    final lastWage = (_all ?? const <WorkDay>[])
        .map((e) => e.wage)
        .firstWhere((w) => w > 0, orElse: () => 700);
    final entry = await Navigator.of(context).push<WorkDay>(
      MaterialPageRoute(
        builder: (_) => AppScope(
          state: app,
          child: _WorkForm(
            today: _today,
            knownWorkers: known,
            bought: bought,
            wage: lastWage,
          ),
        ),
      ),
    );
    if (entry == null) return;
    await app.worksheet.add(app.profile!.id, entry);
    await _load();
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
                  color: const Color(0xFFEFF5F1),
                  child: ListTile(
                    leading: const Icon(Icons.lock_outline, color: _green),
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
          color: const Color(0xFFFDECEA),
          child: ListTile(
            leading: const Icon(Icons.do_not_touch_outlined, color: _red),
            title: Text(
              app.t('ppc.notYet'),
              style: const TextStyle(fontWeight: FontWeight.w700, color: _red),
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
              ? const Color(0xFFFDECEA)
              : r.daysLeft <= 3
              ? const Color(0xFFFFF4E0)
              : null,
          child: ListTile(
            leading: Icon(
              _icon(r.from.type),
              color: r.daysLeft <= 0 ? _red : _amber,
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
                color: r.daysLeft <= 0 ? _red : _amber,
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
        leading: Icon(_icon(e.type), color: _green),
        title: Text('${app.t('work.${e.type.name}')} · ${_date(e.day)}'),
        subtitle: Text(lines.join('\n')),
        isThreeLine: lines.length > 1,
        trailing: IconButton(
          key: Key('delete-${e.id}'),
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            await AppScope.of(context).worksheet.delete(e.id);
            await _load();
          },
        ),
      ),
    );
  }
}

class _WorkForm extends StatefulWidget {
  const _WorkForm({
    required this.today,
    required this.knownWorkers,
    required this.bought,
    required this.wage,
  });
  final DateTime today;
  final List<String> knownWorkers;
  final List<String> bought;
  final double wage;

  @override
  State<_WorkForm> createState() => _WorkFormState();
}

class _WorkFormState extends State<_WorkForm> {
  WorkType _type = WorkType.picking;
  late DateTime _day = widget.today;
  late final List<String> _names = List.of(widget.knownWorkers);
  final Set<String> _present = {};
  late final Set<String> _products = widget.bought.toSet();
  late final _wage = TextEditingController(text: _kg(widget.wage));
  final _green = TextEditingController();
  final _dry = TextEditingController();
  final _newWorker = TextEditingController();
  final _otherProduct = TextEditingController();
  final _note = TextEditingController();
  late final _remind = TextEditingController(
    text: '${defaultRemindDays(_type) ?? ''}',
  );

  @override
  void dispose() {
    for (final c in [
      _wage,
      _green,
      _dry,
      _newWorker,
      _otherProduct,
      _note,
      _remind,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setType(WorkType t) => setState(() {
    _type = t;
    _remind.text = '${defaultRemindDays(t) ?? ''}';
  });

  void _addWorker() {
    final n = _newWorker.text.trim();
    if (n.isEmpty) return;
    setState(() {
      if (!_names.contains(n)) _names.add(n);
      _present.add(n);
      _newWorker.clear();
    });
  }

  WorkDay? _build() {
    if (_present.isEmpty) return null;
    final other = _otherProduct.text.trim();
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
      products: _type == WorkType.spraying
          ? [
              for (final p in widget.bought)
                if (_products.contains(p)) p,
              if (other.isNotEmpty) other,
            ]
          : const [],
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
      appBar: AppBar(title: Text(app.t('sheet.add'))),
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
            children: [
              Expanded(
                child: TextField(
                  key: const Key('new-worker'),
                  controller: _newWorker,
                  decoration: InputDecoration(
                    labelText: app.t('sheet.addWorker'),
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
            if (widget.bought.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(app.t('sheet.noBought')),
              ),
            for (var i = 0; i < widget.bought.length; i++)
              CheckboxListTile(
                key: Key('product-$i'),
                contentPadding: EdgeInsets.zero,
                value: _products.contains(widget.bought[i]),
                title: Text(widget.bought[i]),
                onChanged: (v) => setState(
                  () => v == true
                      ? _products.add(widget.bought[i])
                      : _products.remove(widget.bought[i]),
                ),
              ),
            TextField(
              key: const Key('sheet-other-product'),
              controller: _otherProduct,
              decoration: InputDecoration(
                labelText: app.t('sheet.otherProduct'),
              ),
            ),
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
            decoration: InputDecoration(labelText: app.t('sheet.note')),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('sheet-save'),
            onPressed: draft == null
                ? null
                : () => Navigator.of(context).pop(draft),
            child: Text(app.t('sheet.save')),
          ),
        ],
      ),
    );
  }
}
