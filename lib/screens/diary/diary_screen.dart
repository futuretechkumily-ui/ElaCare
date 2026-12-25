import '../common/voice_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../../diary/diary.dart';
import '../../dryer/book.dart' show ReportTable;
import '../../state/app_state.dart';
import '../../worksheet/worksheet.dart';
import '../dryer/dryer_widgets.dart' show ReportView, ShareRow, tableText;
import '../../util/format.dart';
import '../market/lot_widgets.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);
const _red = Color(0xFFB3261E);

IconData _icon(DiaryCategory c) => switch (c) {
  DiaryCategory.fertilizer => Icons.grass,
  DiaryCategory.pesticide => Icons.sanitizer_outlined,
  DiaryCategory.labour => Icons.groups_outlined,
  DiaryCategory.irrigation => Icons.water_drop_outlined,
  DiaryCategory.transport => Icons.local_shipping_outlined,
  DiaryCategory.drying => Icons.local_fire_department_outlined,
  DiaryCategory.otherExpense => Icons.receipt_long_outlined,
  DiaryCategory.cardamomSale ||
  DiaryCategory.pepperSale ||
  DiaryCategory.otherIncome => Icons.savings_outlined,
};

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  List<DiaryEntry>? _all;
  List<WorkDay> _sheet = const [];
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  /// Whole-year view (Jan–Dec of [_month]'s year) instead of one month.
  bool _yearMode = false;

  /// Add wages from the daily sheet to the expenses.
  bool _withSheet = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_all == null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final all = await app.diary.list(app.profile!.id);
    var sheet = const <WorkDay>[];
    try {
      sheet = await app.worksheet.list(app.profile!.id);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _all = all;
        _sheet = sheet;
      });
    }
  }

  void _shift(int steps) => setState(
    () => _month = _yearMode
        ? DateTime(_month.year + steps, _month.month)
        : DateTime(_month.year, _month.month + steps),
  );

  Future<void> _add() async {
    final app = AppScope.of(context);
    final entry = await showModalBottomSheet<DiaryEntry>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppScope(state: app, child: const _EntryForm()),
    );
    if (entry == null) return;
    await app.diary.add(app.profile!.id, entry);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final all = _all;
    final from = _yearMode ? DateTime(_month.year) : _month;
    final to = _yearMode
        ? DateTime(_month.year + 1)
        : DateTime(_month.year, _month.month + 1);
    final month = all == null
        ? <DiaryEntry>[]
        : [
            for (final e in all)
              if (!e.day.isBefore(from) && e.day.isBefore(to)) e,
          ];
    final sum = MonthSummary(month);
    final sheetWages = SheetReport(_sheet, from, to).totalWages;
    final useSheet = _withSheet && sheetWages > 0;
    // Expense rows: diary categories plus daily-sheet wages.
    final rows = <(String, double)>[
      for (final e in sum.byCategory.entries)
        (app.t('cat.${e.key.name}'), e.value),
      if (useSheet) (app.t('diary.sheetWages'), sheetWages),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final spent = sum.expense + (useSheet ? sheetWages : 0);
    final maxCat = rows.fold<double>(0, (a, r) => a > r.$2 ? a : r.$2);
    String pct(double v) =>
        spent == 0 ? '0%' : '${(v / spent * 100).toStringAsFixed(1)}%';
    final label = _yearMode
        ? '${_month.year}'
        : '${app.t('month.${_month.month}')} ${_month.year}';
    final catTable = ReportTable(
      'diary-cats',
      [app.t('diary.category'), app.t('diary.amount'), '%'],
      [
        for (final r in rows) [r.$1, formatInr(r.$2), pct(r.$2)],
      ],
      totals: [app.t('diary.spent'), formatInr(spent), '100%'],
    );
    final monthTable = ReportTable(
      'diary-months',
      [
        app.t('diary.month'),
        app.t('diary.spent'),
        app.t('diary.earned'),
        app.t('diary.balance'),
      ],
      [
        if (_yearMode)
          for (var m = 1; m <= 12; m++)
            () {
              final ms = MonthSummary(inMonth(month, DateTime(_month.year, m)));
              final w = useSheet
                  ? SheetReport(
                      _sheet,
                      DateTime(_month.year, m),
                      DateTime(_month.year, m + 1),
                    ).totalWages
                  : 0.0;
              return [
                app.t('month.$m'),
                formatInr(ms.expense + w),
                formatInr(ms.income),
                formatInr(ms.income - ms.expense - w),
              ];
            }(),
      ],
      totals: [
        app.t('diary.total'),
        formatInr(spent),
        formatInr(sum.income),
        formatInr(sum.income - spent),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(app.t('diary.title'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('diary-add'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(app.t('diary.add')),
      ),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Row(
                  key: const Key('diary-private'),
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: context.ink(_green),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        app.t('diary.private'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  key: const Key('diary-period'),
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(
                        app.t('period.month'),
                        key: const Key('diary-month-mode'),
                      ),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(
                        app.t('period.year'),
                        key: const Key('diary-year-mode'),
                      ),
                    ),
                  ],
                  selected: {_yearMode},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) =>
                      setState(() => _yearMode = v.first),
                ),
                Row(
                  children: [
                    IconButton(
                      key: const Key('month-prev'),
                      onPressed: () => _shift(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        label,
                        key: const Key('month-label'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('month-next'),
                      onPressed: () => _shift(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      alignment: WrapAlignment.spaceAround,
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _stat(app.t('diary.spent'), spent, _red, 'sum-spent'),
                        _stat(
                          app.t('diary.earned'),
                          sum.income,
                          _green,
                          'sum-earned',
                        ),
                        _stat(
                          app.t('diary.balance'),
                          sum.income - spent,
                          sum.income - spent >= 0 ? _green : _red,
                          'sum-balance',
                        ),
                      ],
                    ),
                  ),
                ),
                if (sheetWages > 0)
                  CheckboxListTile(
                    key: const Key('diary-with-sheet'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _withSheet,
                    onChanged: (v) => setState(() => _withSheet = v ?? true),
                    title: Text(
                      '${app.t('diary.addSheet')} (${formatInr(sheetWages)})',
                    ),
                  ),
                if (rows.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    app.t('diary.where'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  for (final r in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(r.$1)),
                              SizedBox(
                                width: 56,
                                child: Text(
                                  pct(r.$2),
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 96,
                                child: Text(
                                  formatInr(r.$2),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          LinearProgressIndicator(
                            value: maxCat == 0 ? 0 : r.$2 / maxCat,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                            color: _red.withValues(alpha: 0.75),
                            backgroundColor: const Color(0xFFF1E4E3),
                          ),
                        ],
                      ),
                    ),
                ],
                if (_yearMode) ...[
                  const SizedBox(height: 16),
                  Text(
                    app.t('diary.byMonth'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  ReportView(monthTable),
                ],
                if (rows.isNotEmpty || sum.income > 0) ...[
                  const SizedBox(height: 8),
                  ShareRow(
                    id: 'diary',
                    text: [
                      tableText('${app.t('diary.title')} · $label', catTable),
                      if (_yearMode)
                        tableText(app.t('diary.byMonth'), monthTable),
                      '${app.t('diary.earned')}: ${formatInr(sum.income)}',
                    ].join('\n'),
                    csv: [
                      catTable.toCsv(),
                      if (_yearMode) ...['', monthTable.toCsv()],
                    ].join('\n'),
                    csvName:
                        'expenses-${_yearMode ? _month.year : '${_month.year}-${_month.month}'}',
                  ),
                ],
                const SizedBox(height: 12),
                if (month.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(app.t('diary.empty'))),
                  ),
                for (final e in month)
                  Dismissible(
                    key: Key('entry-${e.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: _red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) async {
                      await app.diary.delete(e.id);
                      await _load();
                    },
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: e.isIncome
                            ? context.tint(Color(0xFFE8F1EA))
                            : context.tint(Color(0xFFF8E9E8)),
                        child: Icon(
                          _icon(e.category),
                          color: context.ink(e.isIncome ? _green : _red),
                        ),
                      ),
                      title: Text(app.t('cat.${e.category.name}')),
                      subtitle: Text(
                        [
                          formatDate(e.day),
                          if (e.note.isNotEmpty) e.note,
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        '${e.isIncome ? '+' : '−'}${formatInr(e.amount)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.ink(e.isIncome ? _green : _red),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _stat(String label, double v, Color c, String key) => Column(
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      Text(
        formatInr(v),
        key: Key(key),
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: context.ink(c),
        ),
      ),
    ],
  );
}

class _EntryForm extends StatefulWidget {
  const _EntryForm();

  @override
  State<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<_EntryForm> {
  bool _income = false;
  DiaryCategory _cat = DiaryCategory.labour;
  DateTime _day = DateTime.now();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cats = DiaryCategory.values.where((c) => c.isIncome == _income);
    final amount = parseNumber(_amount.text);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(app.t('diary.expense')),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(
                    app.t('diary.income'),
                    key: const Key('kind-income'),
                  ),
                ),
              ],
              selected: {_income},
              onSelectionChanged: (s) => setState(() {
                _income = s.first;
                _cat = DiaryCategory.values.firstWhere(
                  (c) => c.isIncome == _income,
                );
              }),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final c in cats)
                  ChoiceChip(
                    key: Key('cat-${c.name}'),
                    label: Text(app.t('cat.${c.name}')),
                    selected: _cat == c,
                    onSelected: (_) => setState(() => _cat = c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('diary-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: app.t('diary.amount')),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              decoration: InputDecoration(
                labelText: app.t('diary.note'),
                suffixIcon: MicButton(controller: _note),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _day,
                  firstDate: DateTime(2024),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => _day = d);
              },
              icon: const Icon(Icons.event),
              label: Text('${app.t('diary.date')}: ${formatDate(_day)}'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('diary-save'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: _green,
              ),
              onPressed: amount == null || amount <= 0
                  ? null
                  : () => Navigator.of(context).pop(
                      DiaryEntry(
                        id: '',
                        day: DateTime(_day.year, _day.month, _day.day),
                        category: _cat,
                        amount: amount.toDouble(),
                        note: _note.text.trim(),
                      ),
                    ),
              child: Text(app.t('diary.save')),
            ),
          ],
        ),
      ),
    );
  }
}
