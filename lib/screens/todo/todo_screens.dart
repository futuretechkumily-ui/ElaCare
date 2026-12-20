import 'package:material_ui/material_ui.dart';

import '../../advisory/crop_calendar.dart';
import '../../advisory/farm.dart';
import '../../state/app_state.dart';
import '../../todo/todo.dart';
import '../common/future_load.dart';
import '../market/lot_widgets.dart' show formatDate;

const _green = Color(0xFF1E5B3A);

/// Bar colours a planter can pick for a task.
const taskColors = [
  Color(0xFF1E5B3A),
  Color(0xFF24507F),
  Color(0xFF8A5A12),
  Color(0xFF9B2C2C),
  Color(0xFF5A2F6E),
  Color(0xFF0F6B6B),
  Color(0xFFB0681A),
  Color(0xFF4A5560),
];

Color taskColor(int i) => taskColors[i.clamp(0, taskColors.length - 1)];

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// The planter's work plan: a month calendar with coloured bars and the
/// chosen day's jobs to tick.
class WorkPlanScreen extends StatefulWidget {
  const WorkPlanScreen({super.key, this.farm});

  /// For "add from the crop calendar".
  final FarmProfile? farm;

  @override
  State<WorkPlanScreen> createState() => _WorkPlanScreenState();
}

class _WorkPlanScreenState extends State<WorkPlanScreen> {
  Future<List<FarmTask>>? _load;
  late DateTime _month;
  late DateTime _day;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final app = AppScope.of(context);
    final today = dayOnly(app.clock());
    _day = today;
    _month = DateTime(today.year, today.month);
    _load = app.todo.list(app.profile!);
  }

  void _reload() {
    final app = AppScope.of(context);
    final next = app.todo.list(app.profile!);
    setState(() {
      _load = next;
    });
  }

  Future<void> _edit(List<FarmTask> all, [FarmTask? task]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TaskEditorScreen(
          task: task,
          others: [
            for (final t in all)
              if (t.id != task?.id) t,
          ],
          farm: widget.farm,
          day: _day,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _tick(PlannedTask p, bool done) async {
    final app = AppScope.of(context);
    try {
      await app.todo.setDone(app.profile!, p.task, _day, done);
      if (mounted) _reload();
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('todo.title'))),
      body: FutureLoad<List<FarmTask>>(
        future: _load!,
        onRetry: _reload,
        builder: (context, tasks) {
          final plan = planTasks(tasks);
          final due = dueOn(plan, _day);
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            children: [
              _monthHeader(app),
              _MonthGrid(
                month: _month,
                plan: plan,
                selected: _day,
                today: dayOnly(app.clock()),
                onPick: (d) => setState(() => _day = d),
              ),
              const SizedBox(height: 12),
              Text(
                dayOnly(app.clock()) == _day
                    ? app.t('todo.today')
                    : formatDate(_day),
                key: const Key('todo-day-title'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (due.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    app.t(tasks.isEmpty ? 'todo.empty' : 'todo.free'),
                    key: const Key('todo-none'),
                  ),
                ),
              for (final p in due)
                Card(
                  key: Key('todo-${p.task.id}'),
                  child: CheckboxListTile(
                    key: Key('todo-tick-${p.task.id}'),
                    value: p.doneOn(_day),
                    onChanged: (v) => _tick(p, v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: taskColor(p.task.color),
                    title: Text(
                      p.task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration: p.doneOn(_day)
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(_subtitle(app, p)),
                    secondary: IconButton(
                      key: Key('todo-edit-${p.task.id}'),
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _edit(tasks, p.task),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              if (plan.isNotEmpty) ...[
                Text(
                  app.t('todo.allTasks'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                for (final p in plan)
                  ListTile(
                    key: Key('todo-all-${p.task.id}'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 6,
                      height: 32,
                      color: taskColor(p.task.color),
                    ),
                    title: Text(
                      p.task.title,
                      style: TextStyle(
                        decoration: p.finished
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      '${formatDate(p.start)} – ${formatDate(p.end)}'
                      ' · ${app.t('todo.repeat.${p.task.repeat.name}')}',
                    ),
                    onTap: () => _edit(tasks, p.task),
                  ),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('todo-add'),
        icon: const Icon(Icons.add_task),
        label: Text(app.t('todo.add')),
        onPressed: () async {
          final tasks = await (_load ?? Future.value(const <FarmTask>[]))
              .catchError((_) => const <FarmTask>[]);
          if (mounted) await _edit(tasks);
        },
      ),
    );
  }

  String _subtitle(AppState app, PlannedTask p) {
    final n = daysBetween(p.start, _day) + 1;
    return [
      if (p.task.days > 1)
        app
            .t('todo.dayOf')
            .replaceAll('{n}', '$n')
            .replaceAll('{days}', '${p.task.days}'),
      app.t('todo.repeat.${p.task.repeat.name}'),
      if ((p.task.block ?? '').isNotEmpty) p.task.block!,
      if ((p.task.note ?? '').isNotEmpty) p.task.note!,
    ].join(' · ');
  }

  Widget _monthHeader(AppState app) => Row(
    children: [
      IconButton(
        key: const Key('todo-prev'),
        icon: const Icon(Icons.chevron_left),
        onPressed: () => setState(() {
          _month = DateTime(_month.year, _month.month - 1);
        }),
      ),
      Expanded(
        child: Text(
          '${app.t('month.${_month.month}')} ${_month.year}',
          key: const Key('todo-month'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      IconButton(
        key: const Key('todo-next'),
        icon: const Icon(Icons.chevron_right),
        onPressed: () => setState(() {
          _month = DateTime(_month.year, _month.month + 1);
        }),
      ),
    ],
  );
}

/// Month grid, Monday first; each day shows up to three task bars.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.plan,
    required this.selected,
    required this.today,
    required this.onPick,
  });
  final DateTime month;
  final List<PlannedTask> plan;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final lead = first.weekday - 1;
    final daysIn = DateTime(month.year, month.month + 1, 0).day;
    final cells = lead + daysIn;
    final rows = (cells / 7).ceil();
    return Column(
      children: [
        Row(
          children: [
            for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(
                  child: Text(d, style: Theme.of(context).textTheme.bodySmall),
                ),
              ),
          ],
        ),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(context, r * 7 + c - lead + 1, daysIn)),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, int n, int daysIn) {
    if (n < 1 || n > daysIn) return const SizedBox(height: 48);
    final day = DateTime(month.year, month.month, n);
    final bars = [
      for (final p in plan)
        if (p.dueOn(day)) p,
    ];
    final isSel = day == selected;
    final isToday = day == today;
    return InkWell(
      key: Key('todo-cell-$n'),
      onTap: () => onPick(day),
      child: Container(
        height: 48,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: isSel ? _green.withValues(alpha: 0.12) : null,
          border: Border.all(
            color: isToday ? _green : const Color(0xFFE3E7E1),
            width: isToday ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          children: [
            Text(
              '$n',
              style: TextStyle(
                fontSize: 12,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            for (final p in bars.take(3))
              Container(
                height: 4,
                margin: const EdgeInsets.only(top: 2, left: 2, right: 2),
                decoration: BoxDecoration(
                  color: taskColor(p.task.color)
                      .withValues(alpha: p.doneOn(day) ? 0.35 : 1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            if (bars.length > 3)
              const Text('+', style: TextStyle(fontSize: 9, height: 1)),
          ],
        ),
      ),
    );
  }
}

/// Add or change one task.
class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({
    super.key,
    this.task,
    this.others = const [],
    this.farm,
    this.day,
  });
  final FarmTask? task;

  /// Tasks this one may follow.
  final List<FarmTask> others;
  final FarmProfile? farm;

  /// Start day for a new task (the day picked on the calendar).
  final DateTime? day;

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  final _title = TextEditingController();
  final _days = TextEditingController(text: '1');
  final _block = TextEditingController();
  final _note = TextEditingController();
  late DateTime _start;
  TaskRepeat _repeat = TaskRepeat.once;
  String? _after;
  int _color = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _start = dayOnly(t?.startDay ?? widget.day ?? DateTime.now());
    if (t != null) {
      _title.text = t.title;
      _days.text = '${t.days}';
      _block.text = t.block ?? '';
      _note.text = t.note ?? '';
      _repeat = t.repeat;
      _after = widget.others.any((o) => o.id == t.afterId) ? t.afterId : null;
      _color = t.color;
    } else {
      _color = widget.others.length % taskColors.length;
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _days, _block, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _fromCalendar() async {
    final app = AppScope.of(context);
    final farm = widget.farm;
    if (farm == null) return;
    final list = upcomingTasks(farm.cropAges, app.clock(), days: 120);
    final picked = await showModalBottomSheet<CalendarTask>(
      context: context,
      showDragHandle: true,
      builder: (c) => ListView(
        children: [
          for (final t in list)
            ListTile(
              key: Key('cal-pick-${t.template.id}'),
              title: Text(app.t(t.template.titleKey)),
              subtitle: Text(
                [formatDate(t.due), ?t.template.chemical].join(' · '),
              ),
              onTap: () => Navigator.pop(c, t),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _title.text = [
        app.t(picked.template.titleKey),
        ?picked.template.chemical,
      ].join(' · ');
      _start = dayOnly(picked.due);
      _after = null;
    });
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final days = int.tryParse(_days.text.trim());
    if (_title.text.trim().isEmpty) {
      _toast(context, app.t('todo.needTitle'));
      return;
    }
    if (days == null || days < 1 || days > 366) {
      _toast(context, app.t('todo.badDays'));
      return;
    }
    final base = widget.task;
    final t = FarmTask(
      id: base?.id ?? '',
      title: _title.text.trim(),
      startDay: _start,
      days: days,
      repeat: _repeat,
      afterId: _after,
      doneDays: base?.doneDays ?? const {},
      note: _note.text,
      block: _block.text,
      farmId: base?.farmId,
      color: _color,
    );
    setState(() => _busy = true);
    try {
      await app.todo.save(app.profile!, t);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        _toast(
          context,
          app.t('$e'.contains('task_loop') ? 'todo.loop' : 'error.generic'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final app = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(app.t('todo.deleteAsk')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(app.t('cancel.short')),
          ),
          FilledButton(
            key: const Key('todo-delete-yes'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(app.t('todo.delete')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await app.todo.delete(app.profile!, widget.task!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t(widget.task == null ? 'todo.add' : 'todo.edit')),
        actions: [
          if (widget.task != null)
            IconButton(
              key: const Key('todo-delete'),
              tooltip: app.t('todo.delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.farm != null && widget.task == null) ...[
            OutlinedButton.icon(
              key: const Key('todo-from-calendar'),
              icon: const Icon(Icons.event_note_outlined),
              label: Text(app.t('todo.fromCalendar')),
              onPressed: _fromCalendar,
            ),
            gap,
          ],
          TextField(
            key: const Key('todo-title'),
            controller: _title,
            maxLength: 120,
            decoration: InputDecoration(
              labelText: app.t('todo.titleField'),
              hintText: app.t('todo.titleHint'),
              border: const OutlineInputBorder(),
            ),
          ),
          DropdownButtonFormField<String?>(
            key: const Key('todo-after'),
            initialValue: _after,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: app.t('todo.after'),
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(app.t('todo.afterNone')),
              ),
              for (final o in widget.others)
                DropdownMenuItem<String?>(
                  value: o.id,
                  child: Text(o.title, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _after = v),
          ),
          gap,
          if (_after == null) ...[
            ListTile(
              key: const Key('todo-start'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: Text(app.t('todo.start')),
              subtitle: Text(formatDate(_start)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _start,
                  firstDate: DateTime(_start.year - 1),
                  lastDate: DateTime(_start.year + 2, 12, 31),
                );
                if (d != null) setState(() => _start = dayOnly(d));
              },
            ),
            gap,
          ] else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(app.t('todo.afterHelp')),
            ),
          TextField(
            key: const Key('todo-days'),
            controller: _days,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: app.t('todo.days'),
              border: const OutlineInputBorder(),
            ),
          ),
          gap,
          Text(app.t('todo.repeat')),
          const SizedBox(height: 6),
          SegmentedButton<TaskRepeat>(
            key: const Key('todo-repeat'),
            segments: [
              for (final r in TaskRepeat.values)
                ButtonSegment(
                  value: r,
                  label: Text(app.t('todo.repeat.${r.name}')),
                ),
            ],
            selected: {_repeat},
            onSelectionChanged: (v) => setState(() => _repeat = v.first),
          ),
          gap,
          TextField(
            key: const Key('todo-block'),
            controller: _block,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: app.t('todo.block'),
              border: const OutlineInputBorder(),
            ),
          ),
          TextField(
            key: const Key('todo-note'),
            controller: _note,
            maxLines: 3,
            maxLength: 1000,
            decoration: InputDecoration(
              labelText: app.t('todo.note'),
              border: const OutlineInputBorder(),
            ),
          ),
          gap,
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < taskColors.length; i++)
                GestureDetector(
                  key: Key('todo-color-$i'),
                  onTap: () => setState(() => _color = i),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: taskColors[i],
                    child: _color == i
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('todo-save'),
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(app.t('todo.save')),
          ),
        ],
      ),
    );
  }
}
