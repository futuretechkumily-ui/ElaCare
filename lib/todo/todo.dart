import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';

/// How a task repeats over its days (migration 0043 `farm_tasks.repeat`).
enum TaskRepeat {
  /// One job over [FarmTask.days] days; ticked once.
  once,

  /// Every day of the span; ticked day by day.
  daily,

  /// Every 7th day from the start; ticked per day.
  weekly,
}

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole days from [a] to [b] (both taken as dates; safe across DST).
int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// One job in the planter's work plan.
class FarmTask {
  const FarmTask({
    required this.id,
    required this.title,
    required this.startDay,
    this.days = 1,
    this.repeat = TaskRepeat.once,
    this.afterId,
    this.doneDays = const {},
    this.note,
    this.block,
    this.farmId,
    this.color = 0,
  });
  final String id;
  final String title;

  /// The day typed in; ignored when [afterId] is set.
  final DateTime startDay;
  final int days;
  final TaskRepeat repeat;

  /// Starts the day after that task's last day.
  final String? afterId;

  /// Days ticked done.
  final Set<DateTime> doneDays;
  final String? note;
  final String? block;
  final String? farmId;

  /// Bar colour, 0-7 ([taskColors]).
  final int color;

  FarmTask copyWith({
    String? title,
    DateTime? startDay,
    int? days,
    TaskRepeat? repeat,
    String? afterId,
    bool clearAfter = false,
    Set<DateTime>? doneDays,
    String? note,
    String? block,
    int? color,
  }) => FarmTask(
    id: id,
    title: title ?? this.title,
    startDay: startDay ?? this.startDay,
    days: days ?? this.days,
    repeat: repeat ?? this.repeat,
    afterId: clearAfter ? null : (afterId ?? this.afterId),
    doneDays: doneDays ?? this.doneDays,
    note: note ?? this.note,
    block: block ?? this.block,
    farmId: farmId,
    color: color ?? this.color,
  );

  Map<String, Object?> toRow() => {
    'title': title.trim(),
    'start_day': _iso(startDay),
    'days': days,
    'repeat': repeat.name,
    'after_id': afterId,
    'done_days': [for (final d in doneDays) _iso(d)],
    'note': (note ?? '').trim().isEmpty ? null : note!.trim(),
    'block': (block ?? '').trim().isEmpty ? null : block!.trim(),
    'farm_id': farmId,
    'color': color,
  };

  factory FarmTask.fromRow(Map<String, dynamic> r) => FarmTask(
    id: r['id'] as String,
    title: (r['title'] as String?) ?? '',
    startDay: DateTime.parse(r['start_day'] as String),
    days: (r['days'] as num?)?.toInt() ?? 1,
    repeat: TaskRepeat.values.asNameMap()[r['repeat']] ?? TaskRepeat.once,
    afterId: r['after_id'] as String?,
    doneDays: {
      for (final d in (r['done_days'] as List?) ?? const [])
        DateTime.parse(d as String),
    },
    note: r['note'] as String?,
    block: r['block'] as String?,
    farmId: r['farm_id'] as String?,
    color: (r['color'] as num?)?.toInt() ?? 0,
  );
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// A task placed on the calendar: the day it really starts after following
/// "after" links (a longer task moves every task after it).
class PlannedTask {
  const PlannedTask(this.task, this.start);
  final FarmTask task;
  final DateTime start;

  DateTime get end => addDays(start, task.days - 1);

  bool covers(DateTime day) {
    final d = dayOnly(day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  /// True when the task asks for work on [day].
  bool dueOn(DateTime day) {
    if (!covers(day)) return false;
    return switch (task.repeat) {
      TaskRepeat.once => true,
      TaskRepeat.daily => true,
      TaskRepeat.weekly => daysBetween(start, day) % 7 == 0,
    };
  }

  /// Ticked for [day] (a one-off job counts as done once ticked on any day).
  bool doneOn(DateTime day) => task.repeat == TaskRepeat.once
      ? task.doneDays.isNotEmpty
      : task.doneDays.contains(dayOnly(day));

  bool get finished =>
      task.repeat == TaskRepeat.once ? task.doneDays.isNotEmpty : false;
}

/// Places every task; chains follow "after" links (loops and missing
/// links fall back to the typed start day). Same rule as the database
/// function farm_task_starts().
List<PlannedTask> planTasks(List<FarmTask> tasks) {
  final byId = {for (final t in tasks) t.id: t};
  final memo = <String, DateTime>{};
  DateTime startOf(FarmTask t, Set<String> seen) {
    final known = memo[t.id];
    if (known != null) return known;
    final prev = t.afterId == null ? null : byId[t.afterId];
    DateTime s;
    if (prev == null || seen.contains(prev.id) || seen.length > 60) {
      s = dayOnly(t.startDay);
    } else {
      final ps = startOf(prev, {...seen, t.id});
      s = addDays(ps, prev.days);
    }
    return memo[t.id] = s;
  }

  final out = [
    for (final t in tasks) PlannedTask(t, startOf(t, {t.id})),
  ];
  out.sort((a, b) {
    final c = a.start.compareTo(b.start);
    return c != 0 ? c : a.task.title.compareTo(b.task.title);
  });
  return out;
}

/// Tasks with work on [day], not yet ticked first.
List<PlannedTask> dueOn(List<PlannedTask> plan, DateTime day) {
  final list = [
    for (final p in plan)
      if (p.dueOn(day)) p,
  ];
  list.sort((a, b) {
    final da = a.doneOn(day) ? 1 : 0, db = b.doneOn(day) ? 1 : 0;
    return da != db ? da - db : a.task.title.compareTo(b.task.title);
  });
  return list;
}

/// Work plan storage. The 6 AM notification is sent by the server.
abstract class TodoRepository {
  Future<List<FarmTask>> list(Profile me);

  /// Adds ([FarmTask.id] empty) or updates a task; returns it with its id.
  Future<FarmTask> save(Profile me, FarmTask t);
  Future<void> delete(Profile me, FarmTask t);

  /// Ticks / unticks [day] (one-off jobs keep only that day).
  Future<FarmTask> setDone(Profile me, FarmTask t, DateTime day, bool done);
}

Set<DateTime> nextDoneDays(FarmTask t, DateTime day, bool done) {
  final d = dayOnly(day);
  if (t.repeat == TaskRepeat.once) return done ? {d} : {};
  final next = {...t.doneDays};
  if (done) {
    next.add(d);
  } else {
    next.remove(d);
  }
  return next;
}

class DemoTodoRepository implements TodoRepository {
  final Map<String, List<FarmTask>> _byUser = {};
  int _next = 1;

  @override
  Future<List<FarmTask>> list(Profile me) async =>
      List.of(_byUser[me.id] ?? []);

  @override
  Future<FarmTask> save(Profile me, FarmTask t) async {
    final list = _byUser.putIfAbsent(me.id, () => []);
    if (t.afterId != null && _loops(list, t)) throw StateError('task_loop');
    if (t.id.isEmpty) {
      final saved = FarmTask(
        id: 't${_next++}',
        title: t.title.trim(),
        startDay: dayOnly(t.startDay),
        days: t.days,
        repeat: t.repeat,
        afterId: t.afterId,
        doneDays: t.doneDays,
        note: t.note,
        block: t.block,
        farmId: t.farmId,
        color: t.color,
      );
      list.add(saved);
      return saved;
    }
    final i = list.indexWhere((x) => x.id == t.id);
    if (i >= 0) {
      list[i] = t;
    } else {
      list.add(t);
    }
    return t;
  }

  bool _loops(List<FarmTask> list, FarmTask t) {
    final byId = {for (final x in list) x.id: x, if (t.id.isNotEmpty) t.id: t};
    var cur = t.afterId;
    var steps = 0;
    while (cur != null) {
      if (cur == t.id || ++steps > 60) return true;
      cur = byId[cur]?.afterId;
    }
    return false;
  }

  @override
  Future<void> delete(Profile me, FarmTask t) async {
    final list = _byUser[me.id] ?? [];
    list.removeWhere((x) => x.id == t.id);
    // Like "on delete set null": followers keep their own start day.
    for (var i = 0; i < list.length; i++) {
      if (list[i].afterId == t.id) {
        list[i] = list[i].copyWith(clearAfter: true);
      }
    }
  }

  @override
  Future<FarmTask> setDone(Profile me, FarmTask t, DateTime day, bool done) =>
      save(me, t.copyWith(doneDays: nextDoneDays(t, day, done)));
}

class SupabaseTodoRepository implements TodoRepository {
  SupabaseTodoRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<FarmTask>> list(Profile me) async {
    final rows = await _db
        .from('farm_tasks')
        .select()
        .eq('owner_id', me.id)
        .order('start_day');
    return [for (final r in rows) FarmTask.fromRow(r)];
  }

  @override
  Future<FarmTask> save(Profile me, FarmTask t) async {
    final row = t.id.isEmpty
        ? await _db
              .from('farm_tasks')
              .insert({...t.toRow(), 'owner_id': me.id})
              .select()
              .single()
        : await _db
              .from('farm_tasks')
              .update(t.toRow())
              .eq('id', t.id)
              .select()
              .single();
    return FarmTask.fromRow(row);
  }

  @override
  Future<void> delete(Profile me, FarmTask t) =>
      _db.from('farm_tasks').delete().eq('id', t.id);

  @override
  Future<FarmTask> setDone(
    Profile me,
    FarmTask t,
    DateTime day,
    bool done,
  ) async {
    final row = await _db
        .from('farm_tasks')
        .update({
          'done_days': [for (final d in nextDoneDays(t, day, done)) _iso(d)],
        })
        .eq('id', t.id)
        .select()
        .single();
    return FarmTask.fromRow(row);
  }
}
