import 'package:material_ui/material_ui.dart';

import '../../util/wa_format.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../dryer/book.dart';
import '../../dryer/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/call_buttons.dart';
import '../help/help_screen.dart';
import 'dryer_home.dart';
import 'dryer_widgets.dart';
import '../common/app_theme.dart';

/// Adds a planter account; returns its id.
Future<String?> addPlanterDialog(BuildContext context, String dryerId) async {
  final app = AppScope.of(context);
  final name = TextEditingController();
  final phone = TextEditingController();
  final place = TextEditingController();
  final address = TextEditingController();
  final opening = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(app.t('dry.newPlanter')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('np-name'),
              controller: name,
              decoration: InputDecoration(labelText: app.t('dry.planter')),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('np-phone'),
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: app.t('dry.phone')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: place,
              decoration: InputDecoration(labelText: app.t('dry.place')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: address,
              decoration: InputDecoration(labelText: app.t('dry.address')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: opening,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: InputDecoration(labelText: app.t('dry.openingBal')),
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
          key: const Key('np-save'),
          onPressed: () => Navigator.pop(c, true),
          child: Text(app.t('dry.save')),
        ),
      ],
    ),
  );
  if (ok != true || name.text.trim().isEmpty || !context.mounted) return null;
  String? id;
  await dryerTry(context, () async {
    final p = await app.dryer.addPlanter(
      dryerId,
      name: name.text.trim(),
      phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
      place: place.text.trim().isEmpty ? null : place.text.trim(),
      address: address.text.trim().isEmpty ? null : address.text.trim(),
      openingBalance: parseNumber(opening.text) ?? 0,
    );
    id = p.id;
  });
  return id;
}

/// Planter accounts with stock and balance; search by name or phone.
class PlantersTab extends StatefulWidget {
  const PlantersTab({
    super.key,
    required this.book,
    required this.access,
    required this.onChanged,
  });
  final DryerBook book;
  final DryerAccess access;
  final Future<void> Function() onChanged;

  @override
  State<PlantersTab> createState() => _PlantersTabState();
}

class _PlantersTabState extends State<PlantersTab> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = widget.book;
    final q = _q.toLowerCase();
    final list = book.planters
        .where(
          (p) =>
              q.isEmpty ||
              p.name.toLowerCase().contains(q) ||
              (p.phone ?? '').contains(q) ||
              p.code.toLowerCase().contains(q),
        )
        .toList();
    return ListView(
      key: const Key('dry-planters'),
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('planter-search'),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: app.t('dry.search'),
                ),
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
            ),
            IconButton(
              key: const Key('planter-add'),
              tooltip: app.t('dry.newPlanter'),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              onPressed: () async {
                if (await addPlanterDialog(context, book.dryer.id) != null) {
                  await widget.onChanged();
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(app.t('dry.none'))),
          ),
        for (final p in list)
          Card(
            child: ListTile(
              key: Key('planter-${p.code}'),
              leading: CircleAvatar(
                backgroundColor: dryerColor.withValues(alpha: 0.12),
                child: Text(
                  p.code,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.ink(dryerColor),
                  ),
                ),
              ),
              title: Text(p.name),
              subtitle: Text(
                '${app.t('dry.dash.pending')}: ${kgText(book.pendingDrying(planterRef: p.id))}  •  '
                '${app.t('dry.dash.dryStock')}: ${kgText(book.dryStock(planterRef: p.id))}'
                '${widget.access.canMoney ? '\n${app.t('dry.balance')}: ${inr(book.balance(p.id))}' : ''}',
              ),
              isThreeLine: widget.access.canMoney,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PlanterAccountScreen(
                    dryerId: book.dryer.id,
                    planterRef: p.id,
                    access: widget.access,
                    onChanged: widget.onChanged,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One planter: stock, ledger, payments, other charges, statement.
class PlanterAccountScreen extends StatefulWidget {
  const PlanterAccountScreen({
    super.key,
    required this.dryerId,
    required this.planterRef,
    required this.access,
    required this.onChanged,
  });
  final String dryerId;
  final String planterRef;
  final DryerAccess access;
  final Future<void> Function() onChanged;

  @override
  State<PlanterAccountScreen> createState() => _PlanterAccountScreenState();
}

class _PlanterAccountScreenState extends State<PlanterAccountScreen>
    with LoadGuard<PlanterAccountScreen> {
  DryerBook? _book;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final b = await AppScope.read(context).dryer.book(widget.dryerId);
    if (mounted) setState(() => _book = b);
  });

  Future<void> _money({required bool payment}) async {
    final app = AppScope.of(context);
    final amount = TextEditingController();
    final note = TextEditingController();
    var method = 'cash';
    var day = app.clock();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(app.t(payment ? 'dry.addPayment' : 'dry.addCharge')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('money-amount'),
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: app.t('dry.amount')),
                ),
                if (payment)
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: InputDecoration(labelText: app.t('dry.method')),
                    items: [
                      for (final m in payMethods)
                        DropdownMenuItem(
                          value: m,
                          child: Text(app.t('dry.pay.$m')),
                        ),
                    ],
                    onChanged: (v) => set(() => method = v ?? 'cash'),
                  ),
                TextField(
                  key: const Key('money-note'),
                  controller: note,
                  decoration: InputDecoration(
                    labelText: app.t(payment ? 'dry.note' : 'dry.chargeDesc'),
                  ),
                ),
                const SizedBox(height: 12),
                DayField(
                  label: app.t('dry.date'),
                  value: day,
                  onChanged: (d) => set(() => day = d),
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
              key: const Key('money-ok'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(app.t('dry.save')),
            ),
          ],
        ),
      ),
    );
    final a = parseNumber(amount.text);
    if (ok != true || a == null || a <= 0 || !mounted) return;
    if (!payment && note.text.trim().isEmpty) return;
    final saved = await dryerTry(
      context,
      () => payment
          ? app.dryer.addPayment(
              widget.dryerId,
              DryerPayment(
                id: '',
                planterRef: widget.planterRef,
                paidOn: day,
                amount: a,
                method: method,
                note: note.text.trim().isEmpty ? null : note.text.trim(),
              ),
            )
          : app.dryer.addCharge(
              widget.dryerId,
              DryerCharge(
                id: '',
                planterRef: widget.planterRef,
                day: day,
                description: note.text.trim(),
                amount: a,
              ),
            ),
    );
    if (saved) {
      await widget.onChanged();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = _book;
    final p = book?.planter(widget.planterRef);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(p == null ? '' : '${p.code}  ${p.name}'),
      ),
      body: book == null || p == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : _body(context, app, book, p),
    );
  }

  Widget _body(
    BuildContext context,
    AppState app,
    DryerBook book,
    DryerPlanter p,
  ) {
    final ledger = book.ledger(p.id, t: app.t);
    final bal = book.balance(p.id);
    final all = DayRange(DateTime(2024), app.clock());
    final table = book.report('ledger', all, planterRef: p.id, t: app.t);
    final statement = waCard(
      title: book.dryer.name,
      subtitle: '${p.code} · ${p.name}',
      rows: [
        '${app.t('dry.dash.pending')}: ${kgText(book.pendingDrying(planterRef: p.id))}',
        '${app.t('dry.dash.dryStock')}: ${kgText(book.dryStock(planterRef: p.id))}',
        '',
        for (final l in ledger.reversed.take(10).toList().reversed)
          '${dayText(l.date)}  ${l.text}  ${l.debit > 0 ? '+${inr(l.debit)}' : '-${inr(l.credit)}'}',
      ],
      total: '${app.t('dry.balance')}: ${inr(bal)}',
    );
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (p.phone != null) CallButtons(id: 'dp-${p.code}', phone: p.phone!),
        if (p.linked)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(
                  Icons.verified,
                  size: 16,
                  color: context.ink(Color(0xFF1B7F4B)),
                ),
                const SizedBox(width: 4),
                Text(app.t('dry.linked')),
              ],
            ),
          ),
        const SizedBox(height: 8),
        MetricGrid([
          Metric(
            app.t('dry.dash.pending'),
            kgText(book.pendingDrying(planterRef: p.id)),
          ),
          Metric(
            app.t('dry.dash.dryStock'),
            kgText(book.dryStock(planterRef: p.id)),
          ),
          if (widget.access.canMoney)
            Metric(
              app.t('dry.balance'),
              inr(bal),
              color: bal > 0 ? Colors.red.shade700 : const Color(0xFF1B7F4B),
            ),
        ]),
        if (widget.access.canMoney) ...[
          Wrap(
            spacing: 8,
            children: [
              if (widget.access.canPay)
                FilledButton.icon(
                  key: const Key('add-payment'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: dryerColor,
                  ),
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(app.t('dry.addPayment')),
                  onPressed: () => _money(payment: true),
                ),
              OutlinedButton.icon(
                key: const Key('add-charge'),
                icon: const Icon(Icons.add),
                label: Text(app.t('dry.addCharge')),
                onPressed: () => _money(payment: false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            app.t('dry.ledger'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          ReportView(table),
          const SizedBox(height: 8),
          ShareRow(
            id: 'statement',
            text: statement,
            phone: p.phone,
            csv: table.toCsv(),
            csvName: 'ledger-${p.code}',
          ),
        ],
        const SizedBox(height: 12),
        for (final b
            in book.batches.where((b) => b.planterRef == p.id).toList()
              ..sort((a, b) => b.no.compareTo(a.no)))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${app.t('dry.batch')} #${b.no}  •  ${kgText(b.greenKg)} → ${b.dryKg == null ? '?' : kgText(b.dryKg!)} kg',
            ),
            trailing: StatusChip(b.status),
          ),
      ],
    );
  }
}

/// Expenses + day close, reports, settings, staff, activity log.
class MoreTab extends StatelessWidget {
  const MoreTab({
    super.key,
    required this.book,
    required this.access,
    required this.onChanged,
  });
  final DryerBook book;
  final DryerAccess access;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    Widget tile(String key, IconData icon, String title, Widget screen) => Card(
      child: ListTile(
        key: Key(key),
        leading: Icon(icon, color: context.ink(dryerColor)),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => screen)),
      ),
    );
    return ListView(
      key: const Key('dry-more'),
      padding: const EdgeInsets.all(12),
      children: [
        if (access.canMoney)
          tile(
            'more-expenses',
            Icons.receipt_long_outlined,
            app.t('dry.expenses'),
            ExpensesScreen(
              dryerId: book.dryer.id,
              access: access,
              onChanged: onChanged,
            ),
          ),
        if (access.canMoney)
          tile(
            'more-reports',
            Icons.assessment_outlined,
            app.t('dry.reports'),
            ReportsScreen(dryerId: book.dryer.id),
          ),
        if (access.isOwner) ...[
          tile(
            'more-settings',
            Icons.settings_outlined,
            app.t('dry.settings'),
            DryerSettingsScreen(dryerId: book.dryer.id, onChanged: onChanged),
          ),
          tile(
            'more-staff',
            Icons.badge_outlined,
            app.t('dry.staff'),
            StaffScreen(dryerId: book.dryer.id),
          ),
          tile(
            'more-audit',
            Icons.history,
            app.t('dry.audit'),
            AuditScreen(dryerId: book.dryer.id),
          ),
        ],
        tile(
          'more-help',
          Icons.help_outline,
          app.t('help.title'),
          const HelpScreen(),
        ),
        if (!access.canMoney)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(app.t('dry.staffOnly')),
          ),
      ],
    );
  }
}

/// Day-wise expenses; add, delete, close the day (allocation).
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({
    super.key,
    required this.dryerId,
    required this.access,
    required this.onChanged,
  });
  final String dryerId;
  final DryerAccess access;
  final Future<void> Function() onChanged;

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen>
    with LoadGuard<ExpensesScreen> {
  DryerBook? _book;
  late DateTime _day = AppScope.read(context).clock();
  AllocationMethod? _method;
  final _custom = <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final b = await AppScope.read(context).dryer.book(widget.dryerId);
    if (mounted) {
      setState(() {
        _book = b;
        _method ??= b.dryer.allocation;
      });
    }
  });

  Future<void> _after() async {
    await widget.onChanged();
    await _load();
  }

  Future<void> _add() async {
    final app = AppScope.of(context);
    var cat = expenseCategories.first;
    var method = 'cash';
    final amount = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(app.t('dry.addExpense')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  key: const Key('exp-cat'),
                  initialValue: cat,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: app.t('dry.category')),
                  items: [
                    for (final c in expenseCategories)
                      DropdownMenuItem(
                        value: c,
                        child: Text(app.t('dry.cat.$c')),
                      ),
                  ],
                  onChanged: (v) => set(() => cat = v ?? cat),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('exp-amount'),
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: app.t('dry.amount')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  decoration: InputDecoration(labelText: app.t('dry.note')),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: InputDecoration(labelText: app.t('dry.method')),
                  items: [
                    for (final m in payMethods)
                      DropdownMenuItem(
                        value: m,
                        child: Text(app.t('dry.pay.$m')),
                      ),
                  ],
                  onChanged: (v) => set(() => method = v ?? method),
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
              key: const Key('exp-ok'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(app.t('dry.save')),
            ),
          ],
        ),
      ),
    );
    final a = parseNumber(amount.text);
    if (ok != true || a == null || a <= 0 || !mounted) return;
    if (await dryerTry(
      context,
      () => app.dryer.addExpense(
        widget.dryerId,
        DryerExpense(
          id: '',
          day: _day,
          category: cat,
          amount: a,
          description: note.text.trim().isEmpty ? null : note.text.trim(),
          method: method,
        ),
      ),
    )) {
      await _after();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = _book;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(app.t('dry.expenses')),
      ),
      floatingActionButton: book == null || book.isClosed(_day)
          ? null
          : FloatingActionButton.extended(
              key: const Key('exp-add'),
              backgroundColor: dryerColor,
              foregroundColor: Colors.white,
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: Text(app.t('dry.addExpense')),
            ),
      body: book == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : _body(context, app, book),
    );
  }

  Widget _body(BuildContext context, AppState app, DryerBook book) {
    final list = book.expenses
        .where((e) => dayOf(e.day) == dayOf(_day))
        .toList();
    final total = book.expensesIn(DayRange.day(_day));
    final closed = book.isClosed(_day);
    final method = _method ?? AllocationMethod.greenKg;
    final basis = book.basisFor(_day, method);
    Map<String, double> custom() => {
      for (final e in _custom.entries)
        if ((parseNumber(e.value.text) ?? 0) > 0)
          e.key: parseNumber(e.value.text)!,
    };
    final preview = method == AllocationMethod.custom
        ? allocate(_day, total, custom())
        : allocate(_day, total, basis);
    final allocations = closed
        ? book.allocations.where((a) => dayOf(a.day) == dayOf(_day)).toList()
        : preview;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
      children: [
        DayField(
          fieldKey: const Key('exp-day'),
          label: app.t('dry.date'),
          value: _day,
          onChanged: (d) => setState(() => _day = d),
        ),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(app.t('dry.noExpenses')),
          ),
        for (final e in list)
          ListTile(
            key: Key('exp-${e.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${app.t('dry.cat.${e.category}')}  •  ${inr(e.amount)}',
            ),
            subtitle: Text(
              '${app.t('dry.pay.${e.method}')}${e.description == null ? '' : '  •  ${e.description}'}',
            ),
            trailing: closed
                ? null
                : IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await dryerTry(
                        context,
                        () => app.dryer.deleteExpense(widget.dryerId, e.id),
                      )) {
                        await _after();
                      }
                    },
                  ),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            app.t('dry.total'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          trailing: Text(
            inr(total),
            key: const Key('exp-total'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const Divider(),
        if (closed) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lock_outline),
            title: Text(app.t('dry.dayClosed')),
            trailing: widget.access.isOwner
                ? TextButton(
                    key: const Key('day-reopen'),
                    onPressed: () async {
                      if (await dryerTry(
                        context,
                        () => app.dryer.reopenDay(widget.dryerId, _day),
                      )) {
                        await _after();
                      }
                    },
                    child: Text(app.t('dry.reopen')),
                  )
                : null,
          ),
        ] else if (total > 0) ...[
          Text(
            app.t('dry.allocMethod'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final m in AllocationMethod.values)
                ChoiceChip(
                  key: Key('alloc-${m.name}'),
                  label: Text(app.t('dry.alloc.${m.name}')),
                  selected: method == m,
                  onSelected: (_) => setState(() => _method = m),
                ),
            ],
          ),
          if (method == AllocationMethod.custom)
            for (final p in book.planters.where((p) => p.active))
              TextField(
                key: Key('custom-${p.code}'),
                controller: _custom.putIfAbsent(
                  p.id,
                  () => TextEditingController(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: '${p.code} ${p.name} %'),
                onChanged: (_) => setState(() {}),
              ),
        ],
        if (allocations.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            closed ? app.t('dry.r.allocation') : app.t('dry.allocPreview'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final a in allocations)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(book.planterName(a.planterRef)),
              subtitle: Text(
                '${app.t('dry.basis')}: ${kgText(a.basis)}  •  ${a.sharePct.toStringAsFixed(2)}%',
              ),
              trailing: Text(inr(a.amount)),
            ),
        ],
        if (!closed && total > 0) ...[
          const SizedBox(height: 8),
          Text(
            book.dryer.recoverExpenses
                ? app.t('dry.closeDayBill')
                : app.t('dry.closeDayHint'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('day-close'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: dryerColor,
            ),
            icon: const Icon(Icons.lock_outline),
            label: Text(app.t('dry.closeDay')),
            onPressed: () async {
              if (await dryerTry(
                context,
                () => app.dryer.closeDay(
                  widget.dryerId,
                  _day,
                  method,
                  custom: method == AllocationMethod.custom ? custom() : null,
                ),
              )) {
                await _after();
              }
            },
          ),
        ],
      ],
    );
  }
}

/// The 15 reports with a date range, planter filter and share.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.dryerId});
  final String dryerId;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DryerBook? _book;
  String _id = DryerBook.reportIds.first;
  late DateTime _from;
  late DateTime _to;
  String? _planter;

  @override
  void initState() {
    super.initState();
    final now = AppScope.read(context).clock();
    _from = DateTime(now.year, now.month);
    _to = now;
    AppScope.read(context).dryer.book(widget.dryerId).then((b) {
      if (mounted) setState(() => _book = b);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = _book;
    final needsPlanter = _id == 'ledger';
    final planterRef = needsPlanter
        ? (_planter ??
              (book?.planters.isEmpty ?? true ? null : book!.planters.first.id))
        : _planter;
    final table = book == null || (needsPlanter && planterRef == null)
        ? null
        : book.report(
            _id,
            DayRange(_from, _to),
            planterRef: planterRef,
            t: app.t,
          );
    final title = app.t('dry.r.$_id');
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(app.t('dry.reports')),
      ),
      body: book == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                DropdownButtonFormField<String>(
                  key: const Key('report-pick'),
                  initialValue: _id,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: app.t('dry.report')),
                  items: [
                    for (final (i, id) in DryerBook.reportIds.indexed)
                      DropdownMenuItem(
                        value: id,
                        child: Text('${i + 1}. ${app.t('dry.r.$id')}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _id = v ?? _id),
                ),
                Row(
                  children: [
                    Expanded(
                      child: DayField(
                        label: app.t('dry.from'),
                        value: _from,
                        onChanged: (d) => setState(() => _from = d),
                      ),
                    ),
                    Expanded(
                      child: DayField(
                        label: app.t('dry.to'),
                        value: _to,
                        onChanged: (d) => setState(() => _to = d),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: const Key('report-planter'),
                  initialValue: planterRef,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: app.t('dry.planter')),
                  items: [
                    if (!needsPlanter)
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(app.t('dry.all')),
                      ),
                    for (final p in book.planters)
                      DropdownMenuItem<String?>(
                        value: p.id,
                        child: Text('${p.code} ${p.name}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _planter = v),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (table != null) ...[
                  if (table.rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(app.t('dry.none')),
                    )
                  else
                    ReportView(table, key: const Key('report-table')),
                  const SizedBox(height: 8),
                  ShareRow(
                    id: 'report',
                    text:
                        '${book.dryer.name}\n${tableText('$title (${dayText(_from)} - ${dayText(_to)})', table)}',
                    csv: table.toCsv(),
                    csvName: '$_id-${isoDay(_from)}-${isoDay(_to)}',
                  ),
                ],
              ],
            ),
    );
  }
}

/// Owner settings: unit details, labour rate from a date, allocation,
/// recover toggle.
class DryerSettingsScreen extends StatefulWidget {
  const DryerSettingsScreen({
    super.key,
    required this.dryerId,
    required this.onChanged,
  });
  final String dryerId;
  final Future<void> Function() onChanged;

  @override
  State<DryerSettingsScreen> createState() => _DryerSettingsScreenState();
}

class _DryerSettingsScreenState extends State<DryerSettingsScreen>
    with LoadGuard<DryerSettingsScreen> {
  Dryer? _dryer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final b = await AppScope.read(context).dryer.book(widget.dryerId);
    if (mounted) setState(() => _dryer = b.dryer);
  });

  Future<void> _save(Dryer d) async {
    final app = AppScope.of(context);
    if (await dryerTry(context, () => app.dryer.saveDryer(app.profile!, d))) {
      await widget.onChanged();
      await _load();
    }
  }

  Future<void> _rate() async {
    final app = AppScope.of(context);
    final ctrl = TextEditingController(text: kgText(_dryer!.ratePerKg));
    var from = app.clock();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(app.t('dry.newRate')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('rate-new'),
                controller: ctrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: app.t('dry.ratePerKg')),
              ),
              const SizedBox(height: 12),
              DayField(
                label: app.t('dry.effectiveFrom'),
                value: from,
                onChanged: (d) => set(() => from = d),
              ),
              Text(
                app.t('dry.rateHint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(app.t('cancel.short')),
            ),
            FilledButton(
              key: const Key('rate-ok'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(app.t('dry.save')),
            ),
          ],
        ),
      ),
    );
    final r = parseNumber(ctrl.text);
    if (ok != true || r == null || r < 0 || !mounted) return;
    if (await dryerTry(
      context,
      () => app.dryer.setRate(widget.dryerId, r, from),
    )) {
      await widget.onChanged();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = _dryer;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(app.t('dry.settings')),
      ),
      body: d == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              children: [
                ListTile(
                  key: const Key('set-rate'),
                  leading: Icon(
                    Icons.currency_rupee,
                    color: context.ink(dryerColor),
                  ),
                  title: Text(app.t('dry.ratePerKg')),
                  subtitle: Text('₹${kgText(d.ratePerKg)}'),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: _rate,
                ),
                ListTile(
                  leading: Icon(
                    Icons.pie_chart_outline,
                    color: context.ink(dryerColor),
                  ),
                  title: Text(app.t('dry.allocMethod')),
                  subtitle: Wrap(
                    spacing: 6,
                    children: [
                      for (final m in AllocationMethod.values)
                        ChoiceChip(
                          label: Text(app.t('dry.alloc.${m.name}')),
                          selected: d.allocation == m,
                          onSelected: (_) => _save(d.copyWith(allocation: m)),
                        ),
                    ],
                  ),
                ),
                SwitchListTile(
                  key: const Key('set-recover'),
                  secondary: Icon(
                    Icons.call_split,
                    color: context.ink(dryerColor),
                  ),
                  title: Text(app.t('dry.recoverToggle')),
                  subtitle: Text(app.t('dry.recoverHint')),
                  value: d.recoverExpenses,
                  onChanged: (v) => _save(d.copyWith(recoverExpenses: v)),
                ),
                const Divider(),
                ListTile(
                  key: const Key('set-details'),
                  leading: Icon(
                    Icons.edit_location_alt_outlined,
                    color: context.ink(dryerColor),
                  ),
                  title: Text(app.t('dry.setup')),
                  subtitle: Text('${d.name}  •  ${d.place}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (c) => Scaffold(
                        appBar: AppBar(
                          backgroundColor: dryerColor,
                          foregroundColor: Colors.white,
                          title: Text(app.t('dry.setup')),
                        ),
                        body: DryerSetupForm(
                          dryer: d,
                          onSaved: (_) async {
                            Navigator.of(c).pop();
                            await widget.onChanged();
                            await _load();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key, required this.dryerId});
  final String dryerId;

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> with LoadGuard<StaffScreen> {
  List<DryerStaff>? _staff;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final s = await AppScope.read(context).dryer.staff(widget.dryerId);
    if (mounted) setState(() => _staff = s);
  });

  Future<void> _add() async {
    final app = AppScope.of(context);
    final name = TextEditingController();
    final phone = TextEditingController();
    var role = DryerAccess.entry;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(app.t('dry.addStaff')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('staff-name'),
                  controller: name,
                  decoration: InputDecoration(labelText: app.t('dry.name')),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('staff-phone'),
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: app.t('dry.phone')),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<DryerAccess>(
                  initialValue: role,
                  isExpanded: true,
                  items: [
                    for (final r in DryerAccess.values.skip(1))
                      DropdownMenuItem(
                        value: r,
                        child: Text(
                          app.t('dry.role.${r.name}'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => set(() => role = v ?? role),
                ),
                const SizedBox(height: 8),
                Text(
                  app.t('dry.staffHint'),
                  style: Theme.of(context).textTheme.bodySmall,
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
              key: const Key('staff-ok'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(app.t('dry.save')),
            ),
          ],
        ),
      ),
    );
    if (ok != true ||
        name.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        !mounted) {
      return;
    }
    if (await dryerTry(
      context,
      () => app.dryer.addStaff(
        widget.dryerId,
        name.text.trim(),
        phone.text.trim(),
        role,
      ),
    )) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(app.t('dry.staff')),
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('staff-add'),
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        onPressed: _add,
        child: const Icon(Icons.person_add_alt_1),
      ),
      body: _staff == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(app.t('dry.staffHint')),
                ),
                for (final s in _staff!.where((s) => s.active))
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: Text(s.name),
                    subtitle: Text(
                      '${s.phone}  •  ${app.t('dry.role.${s.role.name}')}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await dryerTry(
                          context,
                          () => app.dryer.removeStaff(widget.dryerId, s.id),
                        )) {
                          await _load();
                        }
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class AuditScreen extends StatefulWidget {
  const AuditScreen({super.key, required this.dryerId});
  final String dryerId;

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  Future<List<DryerAudit>>? _list;

  Future<List<DryerAudit>> _fetch() =>
      AppScope.read(context).dryer.audit(widget.dryerId);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _list ??= _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(app.t('dry.audit')),
      ),
      body: FutureBuilder<List<DryerAudit>>(
        future: _list,
        builder: (context, snap) {
          if (snap.hasError) {
            return LoadError(
              error: snap.error!,
              onRetry: () => setState(() => _list = _fetch()),
            );
          }
          final list = snap.data;
          if (list == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (list.isEmpty) return Center(child: Text(app.t('dry.none')));
          return ListView(
            children: [
              for (final a in list)
                ListTile(
                  dense: true,
                  title: Text('${a.action} ${a.entity}'),
                  subtitle: Text(a.summary),
                  trailing: Text(
                    '${dayText(a.at)}\n${a.at.hour.toString().padLeft(2, '0')}:${a.at.minute.toString().padLeft(2, '0')}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
