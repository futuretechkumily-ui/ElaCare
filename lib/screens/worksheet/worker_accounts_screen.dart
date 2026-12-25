import 'package:material_ui/material_ui.dart';

import '../../util/wa_format.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../../worksheet/worksheet.dart';
import '../common/call_buttons.dart';
import '../common/load_error.dart';
import '../dryer/dryer_widgets.dart' show waText;
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

String _d(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

String _num(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

/// Periods offered for a worker statement.
enum StatementPeriod { week, month, lastMonth, all }

(DateTime, DateTime) statementRange(StatementPeriod p, DateTime today) {
  final t = dayOnly(today);
  return switch (p) {
    StatementPeriod.week => (
      weekStart(t),
      weekStart(t).add(const Duration(days: 7)),
    ),
    StatementPeriod.month => (
      DateTime(t.year, t.month),
      DateTime(t.year, t.month + 1),
    ),
    StatementPeriod.lastMonth => (
      DateTime(t.year, t.month - 1),
      DateTime(t.year, t.month),
    ),
    StatementPeriod.all => (DateTime(2000), t.add(const Duration(days: 1))),
  };
}

/// WhatsApp text of a worker's statement, in [lang].
String statementText(
  WorkerStatement s, {
  required String employer,
  required AppLang lang,
}) {
  String t(String k) => tr(k, lang);
  final lastDay = s.end.subtract(const Duration(days: 1));
  final from = s.start.year <= 2000 && s.entries.isNotEmpty
      ? dayOnly(s.entries.first.day)
      : s.start;
  final lines = <String>[
    waHeader(
      '${employer.isEmpty ? 'Ela-Care' : employer} · ${t('acc.title')}',
      '${s.name} · ${_d(from)} – ${_d(lastDay)}',
    ),
    '${t('acc.days')}: ${s.days}',
    '${t('acc.wages')}: ${formatInr(s.wages)}',
  ];
  if (s.advances.isNotEmpty) {
    lines.add('${t('acc.advances')}: ${formatInr(s.advanceTotal)}');
    for (final a in s.advances) {
      lines.add(
        '  • ${_d(a.day)}: ${formatInr(a.amount)}'
        '${a.note.isEmpty ? '' : ' (${a.note})'}',
      );
    }
  } else {
    lines.add('${t('acc.advances')}: ${formatInr(0)}');
  }
  lines.add(
    s.balance >= 0
        ? '*${t('acc.balance')}: ${formatInr(s.balance)}*'
        : '*${t('acc.owes')}: ${formatInr(-s.balance)}*',
  );
  if (s.entries.isNotEmpty) {
    lines.add('');
    lines.add('${t('acc.workDays')}:');
    for (final e in s.entries) {
      lines.add(
        '  ${_d(e.day)} · ${t('work.${e.type.name}')} · ${formatInr(e.wage)}',
      );
    }
  }
  lines.add('');
  lines.add(waFooter);
  return lines.join('\n');
}

/// Every worker on the sheet, with this month's days and balance.
class WorkerAccountsScreen extends StatefulWidget {
  const WorkerAccountsScreen({
    super.key,
    required this.all,
    required this.today,
  });
  final List<WorkDay> all;
  final DateTime today;

  @override
  State<WorkerAccountsScreen> createState() => _WorkerAccountsScreenState();
}

class _WorkerAccountsScreenState extends State<WorkerAccountsScreen> {
  Map<String, SheetPerson>? _people;
  List<Advance> _advances = const [];
  Object? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_people == null && _error == null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    try {
      final people = await app.worksheet.people(app.profile!.id);
      final adv = await app.worksheet.advances(app.profile!.id);
      if (!mounted) return;
      setState(() {
        _people = {for (final p in people) p.name: p};
        _advances = adv;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<String> get _names {
    final names = <String>[];
    for (final e in widget.all) {
      for (final n in e.workers) {
        if (!names.contains(n)) names.add(n);
      }
    }
    for (final n in _people?.keys ?? const <String>[]) {
      if (!names.contains(n)) names.add(n);
    }
    return names..sort();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final (start, end) = statementRange(StatementPeriod.month, widget.today);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('acc.list'))),
      body: _error != null && _people == null
          ? LoadError(
              error: _error!,
              onRetry: () {
                setState(() => _error = null);
                _load();
              },
            )
          : _people == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Text(
                  app.t('acc.listHint'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                if (_names.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(app.t('sheet.empty')),
                  ),
                for (final n in _names)
                  Builder(
                    builder: (context) {
                      final st = WorkerStatement(
                        name: n,
                        all: widget.all,
                        advances: _advances,
                        start: start,
                        end: end,
                      );
                      final phone = _people![n]?.phone;
                      return Card(
                        key: Key('acc-$n'),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: context.tint(Color(0xFFEFF5F1)),
                            child: Icon(
                              Icons.person,
                              color: context.ink(_green),
                            ),
                          ),
                          title: Text(n),
                          subtitle: Text(
                            '${phone ?? app.t('acc.noPhone')}\n'
                            '${app.t('acc.thisMonth')}: ${app.t('sheet.days').replaceAll('{n}', '${st.days}')} · '
                            '${app.t('acc.balance')} ${formatInr(st.balance)}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AppScope(
                                  state: app,
                                  child: WorkerStatementScreen(
                                    name: n,
                                    all: widget.all,
                                    today: widget.today,
                                  ),
                                ),
                              ),
                            );
                            _load();
                          },
                        ),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}

/// One worker: days, wages, advances and balance, sent on WhatsApp.
class WorkerStatementScreen extends StatefulWidget {
  const WorkerStatementScreen({
    super.key,
    required this.name,
    required this.all,
    required this.today,
  });
  final String name;
  final List<WorkDay> all;
  final DateTime today;

  @override
  State<WorkerStatementScreen> createState() => _WorkerStatementScreenState();
}

class _WorkerStatementScreenState extends State<WorkerStatementScreen> {
  StatementPeriod _period = StatementPeriod.month;
  String? _phone;
  List<Advance>? _advances;
  Object? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_advances == null && _error == null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    try {
      final people = await app.worksheet.people(app.profile!.id);
      final adv = await app.worksheet.advances(app.profile!.id);
      if (!mounted) return;
      setState(() {
        _phone = people.where((p) => p.name == widget.name).firstOrNull?.phone;
        _advances = adv;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  WorkerStatement get _statement {
    final (start, end) = statementRange(_period, widget.today);
    return WorkerStatement(
      name: widget.name,
      all: widget.all,
      advances: _advances ?? const [],
      start: start,
      end: end,
    );
  }

  Future<void> _editPhone(AppState app) async {
    final c = TextEditingController(text: _phone ?? '');
    final phone = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.t('acc.phone')),
        content: TextField(
          key: const Key('acc-phone'),
          controller: c,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(prefixText: '+91 '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(app.t('sheet.keep')),
          ),
          FilledButton(
            key: const Key('acc-phone-save'),
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text(app.t('sheet.save')),
          ),
        ],
      ),
    );
    if (phone == null) return;
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('acc.badPhone'))));
      return;
    }
    await app.worksheet.savePerson(
      app.profile!.id,
      SheetPerson(name: widget.name, phone: digits),
    );
    await _load();
  }

  Future<void> _addAdvance(AppState app) async {
    final amount = TextEditingController();
    final note = TextEditingController();
    var day = dayOnly(widget.today);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(app.t('acc.addAdvance')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('adv-amount'),
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: app.t('acc.amount'),
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(_d(day)),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: day,
                      firstDate: day.subtract(const Duration(days: 365)),
                      lastDate: dayOnly(widget.today),
                    );
                    if (d != null) set(() => day = d);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('adv-note'),
                  controller: note,
                  maxLength: 200,
                  decoration: InputDecoration(labelText: app.t('sheet.note')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(app.t('sheet.keep')),
            ),
            FilledButton(
              key: const Key('adv-save'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(app.t('sheet.save')),
            ),
          ],
        ),
      ),
    );
    final value = parseNumber(amount.text);
    if (ok != true || value == null || value <= 0) return;
    await app.worksheet.addAdvance(
      app.profile!.id,
      Advance(
        id: '',
        worker: widget.name,
        day: day,
        amount: value,
        note: note.text.trim(),
      ),
    );
    await _load();
  }

  Future<void> _deleteAdvance(AppState app, Advance a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.t('acc.deleteAdvanceQ')),
        content: Text('${_d(a.day)} · ${formatInr(a.amount)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.t('sheet.keep')),
          ),
          FilledButton(
            key: const Key('adv-delete-yes'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xFF9B2C2C),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('sheet.deleteYes')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.worksheet.deleteAdvance(a.id);
    await _load();
  }

  Future<void> _send(AppState app, AppLang lang) async {
    final text = statementText(
      _statement,
      employer: app.profile?.name ?? '',
      lang: lang,
    );
    await openLink(waText(_phone, text));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (_advances == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: _error != null
            ? LoadError(
                error: _error!,
                onRetry: () {
                  setState(() => _error = null);
                  _load();
                },
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final s = _statement;
    Widget row(String k, String v, {bool bold = false, Key? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(app.t(k))),
          Text(
            v,
            key: key,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              fontSize: bold ? 17 : 15,
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              key: const Key('acc-phone-tile'),
              leading: Icon(Icons.phone_android, color: context.ink(_green)),
              title: Text(_phone ?? app.t('acc.noPhone')),
              subtitle: Text(app.t('acc.phoneHint')),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _editPhone(app),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in StatementPeriod.values)
                ChoiceChip(
                  key: Key('acc-period-${p.name}'),
                  label: Text(app.t('acc.period.${p.name}')),
                  selected: _period == p,
                  onSelected: (_) => setState(() => _period = p),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  row('acc.days', '${s.days}', key: const Key('acc-days')),
                  row(
                    'acc.wages',
                    formatInr(s.wages),
                    key: const Key('acc-wages'),
                  ),
                  row(
                    'acc.advances',
                    formatInr(s.advanceTotal),
                    key: const Key('acc-advances'),
                  ),
                  const Divider(),
                  row(
                    s.balance >= 0 ? 'acc.balance' : 'acc.owes',
                    formatInr(s.balance.abs()),
                    bold: true,
                    key: const Key('acc-balance'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  app.t('acc.advances'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Flexible(
                child: TextButton.icon(
                  key: const Key('acc-add-advance'),
                  icon: const Icon(Icons.add),
                  label: Text(app.t('acc.addAdvance')),
                  onPressed: () => _addAdvance(app),
                ),
              ),
            ],
          ),
          if (s.advances.isEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(app.t('acc.noAdvance')),
            ),
          for (final a in s.advances)
            ListTile(
              dense: true,
              key: Key('adv-${a.id}'),
              leading: const Icon(Icons.payments_outlined),
              title: Text('${_d(a.day)} · ${formatInr(a.amount)}'),
              subtitle: a.note.isEmpty ? null : Text(a.note),
              trailing: IconButton(
                key: Key('adv-delete-${a.id}'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _deleteAdvance(app, a),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            app.t('acc.workDays'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final e in s.entries)
            ListTile(
              dense: true,
              title: Text('${_d(e.day)} · ${app.t('work.${e.type.name}')}'),
              trailing: Text(formatInr(e.wage)),
              subtitle: e.greenKg == null
                  ? null
                  : Text('${_num(e.greenKg!)} kg (${e.workers.length})'),
            ),
          const SizedBox(height: 16),
          Text(
            app.t('acc.sendIn'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final l in coreLangs)
                FilledButton.icon(
                  key: Key('acc-send-${l.code}'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xFF1F8F4E),
                  ),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: Text('WhatsApp · ${l.nativeName}'),
                  onPressed: () => _send(app, l),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
