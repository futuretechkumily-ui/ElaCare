import '../doctor/plant_protection_code.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../inputs/models.dart';

/// Kinds of farm work on the daily sheet.
enum WorkType { picking, spraying, soilWork, other }

/// Default reminder gap in days after the work date (DRAFT, from the expert:
/// next spray 20 days after the spray date, not the purchase date).
int? defaultRemindDays(WorkType t) => switch (t) {
  WorkType.spraying => 20,
  WorkType.soilWork => 30,
  _ => null,
};

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Monday of the week that holds [d].
DateTime weekStart(DateTime d) =>
    dayOnly(d).subtract(Duration(days: d.weekday - DateTime.monday));

/// One line of the daily sheet: one kind of work on one day.
class WorkDay {
  const WorkDay({
    required this.id,
    required this.day,
    required this.type,
    required this.workers,
    this.wage = 0,
    this.greenKg,
    this.dryKg,
    this.products = const [],
    this.remindDays,
    this.note = '',
  });

  final String id;
  final DateTime day;
  final WorkType type;

  /// Names of the workers present for this work.
  final List<String> workers;

  /// Wage per worker for the day.
  final double wage;

  /// Picking only: total green cardamom picked (kg) and, optionally, dry kg.
  final double? greenKg;
  final double? dryKg;

  /// Spraying: medicines used. Soil work: the fertiliser given, if any.
  final List<String> products;

  /// Remind again this many days after [day].
  final int? remindDays;
  final String note;

  double get labourCost => workers.length * wage;

  /// Average green kg picked per worker (200 kg / 20 workers = 10 kg).
  double? get kgPerWorker =>
      greenKg == null || workers.isEmpty ? null : greenKg! / workers.length;

  /// Dry-to-green ratio in percent, when both are known.
  double? get dryPercent => greenKg == null || dryKg == null || greenKg == 0
      ? null
      : dryKg! / greenKg! * 100;

  DateTime? get dueDate =>
      remindDays == null ? null : dayOnly(day).add(Duration(days: remindDays!));

  WorkDay withId(String newId) => WorkDay(
    id: newId,
    day: day,
    type: type,
    workers: workers,
    wage: wage,
    greenKg: greenKg,
    dryKg: dryKg,
    products: products,
    remindDays: remindDays,
    note: note,
  );

  factory WorkDay.fromRow(Map<String, dynamic> r) => WorkDay(
    id: r['id'] as String,
    day: DateTime.parse(r['day'] as String),
    type: WorkType.values.asNameMap()[r['work_type']] ?? WorkType.other,
    workers: [for (final w in (r['workers'] as List? ?? const [])) '$w'],
    wage: (r['wage'] as num? ?? 0).toDouble(),
    greenKg: (r['green_kg'] as num?)?.toDouble(),
    dryKg: (r['dry_kg'] as num?)?.toDouble(),
    products: [for (final p in (r['products'] as List? ?? const [])) '$p'],
    remindDays: r['remind_days'] as int?,
    note: r['note'] as String? ?? '',
  );

  Map<String, dynamic> toRow(String ownerId) => {
    'owner_id': ownerId,
    'day': dayOnly(day).toIso8601String().substring(0, 10),
    'work_type': type.name,
    'workers': workers,
    'wage': wage,
    'green_kg': greenKg,
    'dry_kg': dryKg,
    'products': products,
    'remind_days': remindDays,
    'note': note,
  };
}

/// Days and wages of one worker in one week.
class WorkerWeek {
  WorkerWeek(this.name);
  final String name;
  final Set<DateTime> _days = {};
  final Map<DateTime, double> _wageByDay = {};
  int get days => _days.length;
  double get wages => _wageByDay.values.fold(0, (a, b) => a + b);
}

/// Attendance for the week starting [monday]. A worker on two jobs in one
/// day counts as one day, paid the higher wage of that day.
List<WorkerWeek> weekSummary(List<WorkDay> all, DateTime monday) {
  final start = dayOnly(monday);
  return workerSummary(all, start, start.add(const Duration(days: 7)));
}

/// Days and wages per worker for days in [start, end).
List<WorkerWeek> workerSummary(
  List<WorkDay> all,
  DateTime start,
  DateTime end,
) {
  final byName = <String, WorkerWeek>{};
  for (final e in all) {
    final d = dayOnly(e.day);
    if (d.isBefore(start) || !d.isBefore(end)) continue;
    for (final n in e.workers) {
      final w = byName.putIfAbsent(n, () => WorkerWeek(n));
      w._days.add(d);
      final prev = w._wageByDay[d] ?? 0;
      if (e.wage > prev) w._wageByDay[d] = e.wage;
    }
  }
  return byName.values.toList()..sort(
    (a, b) =>
        b.days != a.days ? b.days.compareTo(a.days) : a.name.compareTo(b.name),
  );
}

/// Report period on the daily sheet.
enum SheetPeriod { week, month, year }

/// First day of the period that holds [d].
DateTime periodStart(SheetPeriod p, DateTime d) => switch (p) {
  SheetPeriod.week => weekStart(d),
  SheetPeriod.month => DateTime(d.year, d.month),
  SheetPeriod.year => DateTime(d.year),
};

/// First day after the period starting at [start]; [steps] moves whole periods.
DateTime periodShift(SheetPeriod p, DateTime start, int steps) => switch (p) {
  SheetPeriod.week => dayOnly(start).add(Duration(days: 7 * steps)),
  SheetPeriod.month => DateTime(start.year, start.month + steps),
  SheetPeriod.year => DateTime(start.year + steps),
};

/// Wage report for one period: per worker, per kind of work, picking kg.
class SheetReport {
  SheetReport(List<WorkDay> all, this.start, this.end) {
    workers = workerSummary(all, start, end);
    for (final e in all) {
      final d = dayOnly(e.day);
      if (d.isBefore(start) || !d.isBefore(end)) continue;
      entries++;
      wagesByType[e.type] = (wagesByType[e.type] ?? 0) + e.labourCost;
      workerDaysByType[e.type] =
          (workerDaysByType[e.type] ?? 0) + e.workers.length;
      if (e.greenKg != null) {
        greenKg += e.greenKg!;
        pickingWorkerDays += e.workers.length;
      }
      if (e.dryKg != null) dryKg += e.dryKg!;
    }
  }

  final DateTime start;
  final DateTime end;
  late final List<WorkerWeek> workers;
  int entries = 0;
  final Map<WorkType, double> wagesByType = {};
  final Map<WorkType, int> workerDaysByType = {};
  double greenKg = 0;
  double dryKg = 0;
  int pickingWorkerDays = 0;

  /// Wages paid: one day per worker per date, at that day's higher wage.
  double get totalWages => workers.fold(0, (a, w) => a + w.wages);
  int get workerDays => workers.fold(0, (a, w) => a + w.days);
  double? get kgPerWorkerDay =>
      pickingWorkerDays == 0 ? null : greenKg / pickingWorkerDays;
}

/// A reminder from the latest spray or soil work.
class WorkReminder {
  const WorkReminder(this.from, this.due, this.daysLeft);
  final WorkDay from;
  final DateTime due;

  /// Negative when overdue.
  final int daysLeft;
}

/// The latest reminder for each work type that has one.
List<WorkReminder> reminders(List<WorkDay> all, DateTime today) {
  final latest = <WorkType, WorkDay>{};
  for (final e in all) {
    if (e.dueDate == null) continue;
    final cur = latest[e.type];
    if (cur == null || e.day.isAfter(cur.day)) latest[e.type] = e;
  }
  final t = dayOnly(today);
  return [
    for (final e in latest.values)
      WorkReminder(e, e.dueDate!, e.dueDate!.difference(t).inDays),
  ]..sort((a, b) => a.due.compareTo(b.due));
}

/// The spray that still blocks picking, from the Plant Protection Code
/// waiting periods: the latest "safe to pick" date of all sprays that is
/// after [today], or null when picking is fine.
({DateTime safeFrom, WorkDay spray})? pickingWait(
  List<WorkDay> all,
  DateTime today,
) {
  final t = dayOnly(today);
  ({DateTime safeFrom, WorkDay spray})? out;
  for (final e in all) {
    if (e.type != WorkType.spraying) continue;
    final d = safeToPickFrom(e.day, e.products);
    if (d == null || !d.isAfter(t)) continue;
    if (out == null || d.isAfter(out.safeFrom)) out = (safeFrom: d, spray: e);
  }
  return out;
}

/// Medicines the planter booked in the app in the last [days] days, newest
/// first, without repeats: "Chemical (Brand)".
List<String> recentPurchases(
  List<Booking> bookings,
  DateTime today, {
  int days = 30,
}) {
  final from = dayOnly(today).subtract(Duration(days: days));
  final sorted = [
    for (final b in bookings)
      if (b.status != BookingStatus.cancelled && !b.createdAt.isBefore(from)) b,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final out = <String>[];
  for (final b in sorted) {
    final label = '${b.product.chemical.name} (${b.product.brand})';
    if (!out.contains(label)) out.add(label);
  }
  return out;
}

/// A person on the daily sheet, with an optional phone for statements.
class SheetPerson {
  const SheetPerson({required this.name, this.phone});
  final String name;
  final String? phone;

  factory SheetPerson.fromRow(Map<String, dynamic> r) =>
      SheetPerson(name: r['name'] as String, phone: r['phone'] as String?);
}

/// Money given to a worker before pay day.
class Advance {
  const Advance({
    required this.id,
    required this.worker,
    required this.day,
    required this.amount,
    this.note = '',
  });
  final String id;
  final String worker;
  final DateTime day;
  final double amount;
  final String note;

  factory Advance.fromRow(Map<String, dynamic> r) => Advance(
    id: r['id'] as String,
    worker: r['worker_name'] as String,
    day: DateTime.parse(r['day'] as String),
    amount: (r['amount'] as num).toDouble(),
    note: r['note'] as String? ?? '',
  );
}

/// One worker's account for days in [start, end): days, wages, advances.
class WorkerStatement {
  WorkerStatement({
    required this.name,
    required List<WorkDay> all,
    required List<Advance> advances,
    required this.start,
    required this.end,
  }) {
    final w = workerSummary(
      all,
      start,
      end,
    ).where((x) => x.name == name).firstOrNull;
    days = w?.days ?? 0;
    wages = w?.wages ?? 0;
    for (final e in all) {
      final d = dayOnly(e.day);
      if (d.isBefore(start) || !d.isBefore(end)) continue;
      if (e.workers.contains(name)) entries.add(e);
    }
    entries.sort((a, b) => a.day.compareTo(b.day));
    this.advances = [
      for (final a in advances)
        if (a.worker == name &&
            !dayOnly(a.day).isBefore(start) &&
            dayOnly(a.day).isBefore(end))
          a,
    ]..sort((a, b) => a.day.compareTo(b.day));
  }

  final String name;
  final DateTime start;
  final DateTime end;
  late final int days;
  late final double wages;
  final List<WorkDay> entries = [];
  late final List<Advance> advances;

  double get advanceTotal => advances.fold(0, (a, b) => a + b.amount);

  /// Still to pay the worker (negative: the worker owes back).
  double get balance => wages - advanceTotal;
}

abstract class WorksheetRepository {
  /// Newest first.
  Future<List<WorkDay>> list(String ownerId);

  /// Adds [entry] and returns its new id.
  Future<String> add(String ownerId, WorkDay entry);
  Future<void> update(String ownerId, WorkDay entry);
  Future<void> delete(String id);

  Future<List<SheetPerson>> people(String ownerId);
  Future<void> savePerson(String ownerId, SheetPerson p);

  Future<List<Advance>> advances(String ownerId);
  Future<void> addAdvance(String ownerId, Advance a);
  Future<void> deleteAdvance(String id);
}

class DemoWorksheetRepository implements WorksheetRepository {
  DemoWorksheetRepository({DateTime? today, this.seed = true})
    : _today = today ?? DateTime.now();
  final DateTime _today;
  final bool seed;
  final Map<String, List<WorkDay>> _byOwner = {};
  final Map<String, Map<String, SheetPerson>> _people = {};
  final Map<String, List<Advance>> _advances = {};
  int _next = 1;

  static const _crew = ['Raju', 'Murugan', 'Selvi', 'Lakshmi', 'Anil'];

  List<WorkDay> _seed() {
    if (!seed) return [];
    DateTime d(int ago) => dayOnly(_today).subtract(Duration(days: ago));
    return [
      WorkDay(
        id: 'w${_next++}',
        day: d(1),
        type: WorkType.picking,
        workers: _crew,
        wage: 700,
        greenKg: 62,
        dryKg: 13.5,
      ),
      WorkDay(
        id: 'w${_next++}',
        day: d(2),
        type: WorkType.picking,
        workers: _crew.sublist(0, 4),
        wage: 700,
        greenKg: 48,
      ),
      WorkDay(
        id: 'w${_next++}',
        day: d(6),
        type: WorkType.spraying,
        workers: const ['Raju', 'Anil'],
        wage: 900,
        products: const ['Quinalphos 25% EC', 'Bordeaux mixture 1%'],
        remindDays: 20,
      ),
      WorkDay(
        id: 'w${_next++}',
        day: d(12),
        type: WorkType.soilWork,
        workers: const ['Murugan', 'Selvi', 'Lakshmi'],
        wage: 700,
        remindDays: 30,
        note: 'Weeding + mulching',
      ),
    ];
  }

  List<WorkDay> _of(String o) => _byOwner.putIfAbsent(o, _seed);

  @override
  Future<List<WorkDay>> list(String ownerId) async =>
      List.of(_of(ownerId))..sort((a, b) => b.day.compareTo(a.day));

  @override
  Future<String> add(String ownerId, WorkDay entry) async {
    final id = 'w${_next++}';
    _of(ownerId).add(entry.withId(id));
    return id;
  }

  @override
  Future<void> update(String ownerId, WorkDay entry) async {
    final l = _of(ownerId);
    final i = l.indexWhere((e) => e.id == entry.id);
    if (i >= 0) l[i] = entry;
  }

  @override
  Future<void> delete(String id) async {
    for (final l in _byOwner.values) {
      l.removeWhere((e) => e.id == id);
    }
  }

  @override
  Future<List<SheetPerson>> people(String ownerId) async =>
      (_people[ownerId] ?? const {}).values.toList();

  @override
  Future<void> savePerson(String ownerId, SheetPerson p) async =>
      (_people[ownerId] ??= {})[p.name] = p;

  @override
  Future<List<Advance>> advances(String ownerId) async =>
      List.of(_advances[ownerId] ?? const []);

  @override
  Future<void> addAdvance(String ownerId, Advance a) async =>
      (_advances[ownerId] ??= []).add(
        Advance(
          id: 'a${_next++}',
          worker: a.worker,
          day: a.day,
          amount: a.amount,
          note: a.note,
        ),
      );

  @override
  Future<void> deleteAdvance(String id) async {
    for (final l in _advances.values) {
      l.removeWhere((a) => a.id == id);
    }
  }
}

class SupabaseWorksheetRepository implements WorksheetRepository {
  SupabaseWorksheetRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<WorkDay>> list(String ownerId) async {
    final rows = await _db
        .from('work_days')
        .select()
        .eq('owner_id', ownerId)
        .order('day', ascending: false)
        .limit(1000);
    return [for (final r in rows) WorkDay.fromRow(r)];
  }

  @override
  Future<String> add(String ownerId, WorkDay e) async {
    final row = await _db
        .from('work_days')
        .insert(e.toRow(ownerId))
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<void> update(String ownerId, WorkDay e) =>
      _db.from('work_days').update(e.toRow(ownerId)).eq('id', e.id);

  @override
  Future<void> delete(String id) => _db.from('work_days').delete().eq('id', id);

  @override
  Future<List<SheetPerson>> people(String ownerId) async {
    final rows = await _db
        .from('sheet_people')
        .select()
        .eq('owner_id', ownerId)
        .order('name');
    return [for (final r in rows) SheetPerson.fromRow(r)];
  }

  @override
  Future<void> savePerson(String ownerId, SheetPerson p) =>
      _db.from('sheet_people').upsert({
        'owner_id': ownerId,
        'name': p.name,
        'phone': p.phone,
      }, onConflict: 'owner_id,name');

  @override
  Future<List<Advance>> advances(String ownerId) async {
    final rows = await _db
        .from('sheet_advances')
        .select()
        .eq('owner_id', ownerId)
        .order('day', ascending: false)
        .limit(2000);
    return [for (final r in rows) Advance.fromRow(r)];
  }

  @override
  Future<void> addAdvance(String ownerId, Advance a) =>
      _db.from('sheet_advances').insert({
        'owner_id': ownerId,
        'worker_name': a.worker,
        'day': dayOnly(a.day).toIso8601String().substring(0, 10),
        'amount': a.amount,
        'note': a.note,
      });

  @override
  Future<void> deleteAdvance(String id) =>
      _db.from('sheet_advances').delete().eq('id', id);
}
