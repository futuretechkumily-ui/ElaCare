import 'package:material_ui/material_ui.dart';

import '../../diary/diary.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../market/lot_widgets.dart';

const _green = Color(0xFF1E5B3A);
const _red = Color(0xFFB3261E);

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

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
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_all == null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final all = await app.diary.list(app.profile!.id);
    if (mounted) setState(() => _all = all);
  }

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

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
    final month = all == null ? <DiaryEntry>[] : inMonth(all, _month);
    final sum = MonthSummary(month);
    final maxCat = sum.byCategory.values.fold<double>(
      0,
      (a, b) => a > b ? a : b,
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
                    const Icon(Icons.lock_outline, size: 16, color: _green),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        app.t('diary.private'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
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
                        '${_months[_month.month - 1]} ${_month.year}',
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
                        _stat(
                          app.t('diary.spent'),
                          sum.expense,
                          _red,
                          'sum-spent',
                        ),
                        _stat(
                          app.t('diary.earned'),
                          sum.income,
                          _green,
                          'sum-earned',
                        ),
                        _stat(
                          app.t('diary.balance'),
                          sum.balance,
                          sum.balance >= 0 ? _green : _red,
                          'sum-balance',
                        ),
                      ],
                    ),
                  ),
                ),
                if (sum.byCategory.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    app.t('diary.where'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  for (final e
                      in (sum.byCategory.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value))))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(app.t('cat.${e.key.name}'))),
                              Text(formatInr(e.value)),
                            ],
                          ),
                          const SizedBox(height: 3),
                          LinearProgressIndicator(
                            value: maxCat == 0 ? 0 : e.value / maxCat,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                            color: _red.withValues(alpha: 0.75),
                            backgroundColor: const Color(0xFFF1E4E3),
                          ),
                        ],
                      ),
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
                            ? const Color(0xFFE8F1EA)
                            : const Color(0xFFF8E9E8),
                        child: Icon(
                          _icon(e.category),
                          color: e.isIncome ? _green : _red,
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
                          color: e.isIncome ? _green : _red,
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
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c),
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
              decoration: InputDecoration(labelText: app.t('diary.note')),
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
              style: FilledButton.styleFrom(backgroundColor: _green),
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
