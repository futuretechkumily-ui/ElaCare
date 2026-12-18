import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../market/models.dart' show LotPhoto;
import '../services/auth_service.dart';
import 'book.dart';
import 'models.dart';

/// A business rule the server (or demo) refused, e.g. 'green_stock_exceeded'.
class DryerRuleException implements Exception {
  DryerRuleException(this.code);
  final String code;
  @override
  String toString() => code;
}

const _ruleCodes = [
  'green_stock_exceeded',
  'dry_stock_exceeded',
  'dry_below_delivered',
  'green_below_batched',
  'dry_kg_required',
  'batch_not_dried',
  'day_closed',
  'not_allowed',
  'locked',
];

Never _rethrow(Object e) {
  final s = e.toString();
  for (final c in _ruleCodes) {
    if (s.contains(c)) throw DryerRuleException(c);
  }
  throw e;
}

abstract class DryerRepository {
  /// The unit the user owns or works at, and their access.
  Future<(Dryer, DryerAccess)?> myDryer(Profile me);

  /// Create or update the unit (owner).
  Future<Dryer> saveDryer(Profile me, Dryer d);

  /// Today's free space (owner / manager).
  Future<void> setFreeSpace(String dryerId, double kg, DateTime day);

  /// New labour rate from a date (old receipts keep their rate).
  Future<void> setRate(String dryerId, double rate, DateTime from);

  Future<DryerBook> book(String dryerId);

  Future<DryerPlanter> addPlanter(
    String dryerId, {
    required String name,
    String? phone,
    String? address,
    String? place,
    double openingBalance = 0,
  });

  Future<DryerReceipt> addReceipt(
    String dryerId, {
    required String planterRef,
    required DateTime receivedAt,
    required double greenKg,
    required int bags,
    List<double> bagWeights = const [],
    String? quality,
    double? moisture,
    String? receivedBy,
    String? remarks,
    List<Uint8List> photos = const [],
  });

  Future<DryerBatch> addBatch(
    String dryerId, {
    required DryerReceipt receipt,
    required double greenKg,
    required double ratio,
    String? method,
  });

  Future<void> updateBatch(DryerBatch b);

  Future<DryerDelivery> addDelivery(
    String dryerId, {
    required DryerBatch batch,
    required double dryKg,
    required DateTime day,
    int bags = 1,
    String? deliveredBy,
    String? receivedBy,
  });

  Future<void> addExpense(String dryerId, DryerExpense e);
  Future<void> deleteExpense(String dryerId, String id);
  Future<void> addCharge(String dryerId, DryerCharge c);
  Future<void> addPayment(String dryerId, DryerPayment p);

  /// Splits the day's expenses once. [custom] = planterRef -> percent.
  Future<void> closeDay(
    String dryerId,
    DateTime day,
    AllocationMethod method, {
    Map<String, double>? custom,
  });
  Future<void> reopenDay(String dryerId, DateTime day);

  Future<List<DryerStaff>> staff(String dryerId);
  Future<void> addStaff(
    String dryerId,
    String name,
    String phone,
    DryerAccess role,
  );
  Future<void> removeStaff(String dryerId, String id);

  Future<void> answerSlot(String slotId, bool accept);
  Future<List<DryerAudit>> audit(String dryerId);

  // Planter side
  Future<List<DryerListing>> finder(double? lat, double? lon);
  Future<void> requestSlot(
    Profile me,
    String dryerId, {
    required DateTime day,
    required double approxKg,
    String? note,
  });
  Future<List<DryerSlot>> mySlots(Profile me);

  /// The planter's own records at every unit (by login or phone).
  Future<List<DryerBook>> myDrying(Profile me);

  // Admin
  Future<List<Dryer>> pendingDryers();
  Future<void> approveDryer(String id, bool approved);
}

// ---------------------------------------------------------------------------
// Demo (in memory, same rules as the database)
// ---------------------------------------------------------------------------

class _Unit {
  _Unit(this.dryer);
  Dryer dryer;
  final planters = <DryerPlanter>[];
  final receipts = <DryerReceipt>[];
  final batches = <DryerBatch>[];
  final deliveries = <DryerDelivery>[];
  final expenses = <DryerExpense>[];
  final charges = <DryerCharge>[];
  final payments = <DryerPayment>[];
  final days = <DryerDay>[];
  final allocations = <DryerAllocation>[];
  final staff = <DryerStaff>[];
  final rates = <(DateTime, double)>[];
  final audit = <DryerAudit>[];
}

class DemoDryerRepository implements DryerRepository {
  DemoDryerRepository({DateTime Function()? clock, bool seed = true})
    : _clock = clock ?? DateTime.now {
    if (seed) _seed();
  }
  final DateTime Function() _clock;
  final _units = <String, _Unit>{};
  final _owners = <String, String>{}; // owner id -> unit id
  final _slots = <DryerSlot>[];
  final _slotPlanter = <String, String>{};
  int _id = 0;
  String _next(String p) => '$p-${++_id}';

  /// Demo phone of the sample planter who has records at the sample unit.
  static const demoPlanterPhone = '+919000000011';

  void _seed() {
    final now = _clock();
    final today = dayOf(now);
    for (final (i, (name, place, lat, lon, cap, free, rate)) in [
      (
        'Kumily Cardamom Dryers (sample)',
        'Kumily',
        9.6112,
        77.1690,
        1500.0,
        600.0,
        12.0,
      ),
      (
        'Vandanmedu Drying Centre (sample)',
        'Vandanmedu',
        9.7031,
        77.1578,
        2000.0,
        0.0,
        11.5,
      ),
      (
        'Puttady Spice Dryer (sample)',
        'Puttady',
        9.7352,
        77.1811,
        800.0,
        300.0,
        12.5,
      ),
    ].indexed) {
      final id = 'demo-dryer-$i';
      _units[id] = _Unit(
        Dryer(
          id: id,
          ownerId: 'demo-dryer-owner-$i',
          name: name,
          place: place,
          lat: lat,
          lon: lon,
          phone: '+91900000006$i',
          capacityKg: cap,
          freeKg: free,
          freeOn: today,
          ratePerKg: rate,
          methods: const ['Electric', 'Firewood'],
          services: const ['Pickup', 'Grading', 'Packing'],
          hours: '6 AM - 8 PM',
          approved: true,
        ),
      )..rates.add((DateTime(2026), rate));
    }
    // Sample records for the demo planter at the first unit.
    final u = _units['demo-dryer-0']!;
    final p = DryerPlanter(
      id: 'demo-dp-1',
      code: 'P001',
      name: 'Demo planter',
      phone: demoPlanterPhone,
      linked: true,
      createdAt: today.subtract(const Duration(days: 30)),
    );
    u.planters.add(p);
    final r = DryerReceipt(
      id: 'demo-dr-1',
      no: 1,
      planterRef: p.id,
      receivedAt: today.subtract(const Duration(days: 3)),
      greenKg: 600,
      bags: 12,
      labourRate: 12,
    );
    u.receipts.add(r);
    u.batches.add(
      DryerBatch(
        id: 'demo-db-1',
        no: 1,
        receiptId: r.id,
        planterRef: p.id,
        greenKg: 600,
        ratio: 6,
        status: BatchStatus.ready,
        startedOn: today.subtract(const Duration(days: 3)),
        completedOn: today.subtract(const Duration(days: 1)),
        dryKg: 101,
        createdAt: today.subtract(const Duration(days: 3)),
      ),
    );
    u.deliveries.add(
      DryerDelivery(
        id: 'demo-dd-1',
        no: 1,
        batchId: 'demo-db-1',
        planterRef: p.id,
        dryKg: 60,
        deliveredOn: today,
      ),
    );
    u.payments.add(
      DryerPayment(
        id: 'demo-dpay-1',
        planterRef: p.id,
        paidOn: today,
        amount: 5000,
      ),
    );
  }

  _Unit _u(String id) => _units[id]!;

  void _log(_Unit u, String action, String entity, String summary) =>
      u.audit.insert(
        0,
        DryerAudit(
          at: _clock(),
          action: action,
          entity: entity,
          summary: summary,
        ),
      );

  void _openDay(_Unit u, DateTime day) {
    if (u.days.any((d) => dayOf(d.day) == dayOf(day))) {
      throw DryerRuleException('day_closed');
    }
  }

  DryerBook _bookOf(_Unit u) => DryerBook(
    dryer: u.dryer,
    planters: List.of(u.planters),
    receipts: List.of(u.receipts),
    batches: List.of(u.batches),
    deliveries: List.of(u.deliveries),
    expenses: List.of(u.expenses),
    charges: List.of(u.charges),
    payments: List.of(u.payments),
    days: List.of(u.days),
    allocations: List.of(u.allocations),
    slots: [
      for (final s in _slots)
        if (s.dryerId == u.dryer.id) s,
    ],
  );

  @override
  Future<(Dryer, DryerAccess)?> myDryer(Profile me) async {
    final id = _owners[me.id];
    if (id != null) return (_u(id).dryer, DryerAccess.owner);
    for (final u in _units.values) {
      for (final s in u.staff) {
        if (s.active && _phone10(s.phone) == _phone10(me.phone)) {
          return (u.dryer, s.role);
        }
      }
    }
    return null;
  }

  @override
  Future<Dryer> saveDryer(Profile me, Dryer d) async {
    final id = d.id.isEmpty ? _next('dryer') : d.id;
    final existing = _units[id];
    final saved = d.copyWith(
      id: id,
      approved: existing?.dryer.approved ?? true,
    );
    if (existing == null) {
      _units[id] = _Unit(saved)..rates.add((dayOf(_clock()), saved.ratePerKg));
      _owners[me.id] = id;
    } else {
      existing.dryer = saved;
    }
    return saved;
  }

  @override
  Future<void> setFreeSpace(String dryerId, double kg, DateTime day) async {
    final u = _u(dryerId);
    u.dryer = u.dryer.copyWith(freeKg: kg, freeOn: dayOf(day));
  }

  @override
  Future<void> setRate(String dryerId, double rate, DateTime from) async {
    final u = _u(dryerId);
    u.rates
      ..removeWhere((r) => r.$1 == dayOf(from))
      ..add((dayOf(from), rate))
      ..sort((a, b) => a.$1.compareTo(b.$1));
    if (!dayOf(from).isAfter(dayOf(_clock()))) {
      u.dryer = u.dryer.copyWith(ratePerKg: rate);
    }
    _log(u, 'insert', 'dryer_rates', '₹$rate from ${isoDay(from)}');
  }

  double _rateOn(_Unit u, DateTime day) {
    double? rate;
    for (final r in u.rates) {
      if (!r.$1.isAfter(dayOf(day))) rate = r.$2;
    }
    return rate ?? u.dryer.ratePerKg;
  }

  @override
  Future<DryerBook> book(String dryerId) async => _bookOf(_u(dryerId));

  @override
  Future<DryerPlanter> addPlanter(
    String dryerId, {
    required String name,
    String? phone,
    String? address,
    String? place,
    double openingBalance = 0,
  }) async {
    final u = _u(dryerId);
    final p = DryerPlanter(
      id: _next('dp'),
      code: 'P${(u.planters.length + 1).toString().padLeft(3, '0')}',
      name: name.trim(),
      phone: phone,
      address: address,
      place: place,
      openingBalance: openingBalance,
      createdAt: _clock(),
    );
    u.planters.add(p);
    _log(u, 'insert', 'dryer_planters', p.name);
    return p;
  }

  @override
  Future<DryerReceipt> addReceipt(
    String dryerId, {
    required String planterRef,
    required DateTime receivedAt,
    required double greenKg,
    required int bags,
    List<double> bagWeights = const [],
    String? quality,
    double? moisture,
    String? receivedBy,
    String? remarks,
    List<Uint8List> photos = const [],
  }) async {
    final u = _u(dryerId);
    _openDay(u, receivedAt);
    final r = DryerReceipt(
      id: _next('dr'),
      no: u.receipts.fold<int>(0, (a, x) => max(a, x.no)) + 1,
      planterRef: planterRef,
      receivedAt: receivedAt,
      greenKg: kg3(greenKg),
      bags: bags,
      bagWeights: bagWeights,
      quality: quality,
      moisture: moisture,
      labourRate: _rateOn(u, receivedAt),
      receivedBy: receivedBy,
      remarks: remarks,
      photos: [for (final b in photos) LotPhoto(bytes: b)],
    );
    u.receipts.add(r);
    _log(u, 'insert', 'dryer_receipts', '#${r.no} ${r.greenKg} kg');
    return r;
  }

  @override
  Future<DryerBatch> addBatch(
    String dryerId, {
    required DryerReceipt receipt,
    required double greenKg,
    required double ratio,
    String? method,
  }) async {
    final u = _u(dryerId);
    final used = u.batches
        .where((b) => b.receiptId == receipt.id)
        .fold<double>(0, (a, b) => a + b.greenKg);
    if (kg3(used + greenKg) > receipt.greenKg) {
      throw DryerRuleException('green_stock_exceeded');
    }
    final b = DryerBatch(
      id: _next('db'),
      no: u.batches.fold<int>(0, (a, x) => max(a, x.no)) + 1,
      receiptId: receipt.id,
      planterRef: receipt.planterRef,
      greenKg: kg3(greenKg),
      ratio: ratio,
      method: method,
      createdAt: _clock(),
    );
    u.batches.add(b);
    _log(u, 'insert', 'dryer_batches', '#${b.no} ${b.greenKg} kg');
    return b;
  }

  @override
  Future<void> updateBatch(DryerBatch b) async {
    final u = _u(_unitOfBatch(b.id));
    final i = u.batches.indexWhere((x) => x.id == b.id);
    var nb = b;
    final today = dayOf(_clock());
    if (nb.status != BatchStatus.waiting && nb.startedOn == null) {
      nb = nb.copyWith(startedOn: today);
    }
    if ({
          BatchStatus.completed,
          BatchStatus.ready,
          BatchStatus.delivered,
        }.contains(nb.status) &&
        nb.completedOn == null) {
      nb = nb.copyWith(completedOn: today);
    }
    if ({
          BatchStatus.completed,
          BatchStatus.ready,
          BatchStatus.delivered,
        }.contains(nb.status) &&
        nb.dryKg == null) {
      throw DryerRuleException('dry_kg_required');
    }
    if (nb.dryKg != null) {
      final out = u.deliveries
          .where((d) => d.batchId == b.id)
          .fold<double>(0, (a, d) => a + d.dryKg);
      if (nb.dryKg! < out) throw DryerRuleException('dry_below_delivered');
    }
    u.batches[i] = nb;
    _log(u, 'update', 'dryer_batches', '#${nb.no} ${nb.status.name}');
  }

  String _unitOfBatch(String id) => _units.entries
      .firstWhere((e) => e.value.batches.any((b) => b.id == id))
      .key;

  @override
  Future<DryerDelivery> addDelivery(
    String dryerId, {
    required DryerBatch batch,
    required double dryKg,
    required DateTime day,
    int bags = 1,
    String? deliveredBy,
    String? receivedBy,
  }) async {
    final u = _u(dryerId);
    final b = u.batches.firstWhere((x) => x.id == batch.id);
    if (b.dryKg == null) throw DryerRuleException('batch_not_dried');
    final out = u.deliveries
        .where((d) => d.batchId == b.id)
        .fold<double>(0, (a, d) => a + d.dryKg);
    if (kg3(out + dryKg) > b.dryKg!) {
      throw DryerRuleException('dry_stock_exceeded');
    }
    final d = DryerDelivery(
      id: _next('dd'),
      no: u.deliveries.fold<int>(0, (a, x) => max(a, x.no)) + 1,
      batchId: b.id,
      planterRef: b.planterRef,
      dryKg: kg3(dryKg),
      deliveredOn: dayOf(day),
      bags: bags,
      deliveredBy: deliveredBy,
      receivedBy: receivedBy,
    );
    u.deliveries.add(d);
    if (kg3(out + dryKg) >= b.dryKg!) {
      u.batches[u.batches.indexOf(b)] = b.copyWith(
        status: BatchStatus.delivered,
      );
    }
    _log(u, 'insert', 'dryer_deliveries', '#${d.no} ${d.dryKg} kg');
    return d;
  }

  @override
  Future<void> addExpense(String dryerId, DryerExpense e) async {
    final u = _u(dryerId);
    _openDay(u, e.day);
    u.expenses.add(
      DryerExpense(
        id: _next('de'),
        day: dayOf(e.day),
        category: e.category,
        amount: money(e.amount),
        description: e.description,
        method: e.method,
      ),
    );
    _log(u, 'insert', 'dryer_expenses', '${e.category} ${e.amount}');
  }

  @override
  Future<void> deleteExpense(String dryerId, String id) async {
    final u = _u(dryerId);
    final e = u.expenses.firstWhere((x) => x.id == id);
    _openDay(u, e.day);
    u.expenses.remove(e);
    _log(u, 'delete', 'dryer_expenses', '${e.category} ${e.amount}');
  }

  @override
  Future<void> addCharge(String dryerId, DryerCharge c) async {
    final u = _u(dryerId);
    u.charges.add(
      DryerCharge(
        id: _next('dc'),
        planterRef: c.planterRef,
        day: dayOf(c.day),
        description: c.description,
        amount: money(c.amount),
      ),
    );
    _log(u, 'insert', 'dryer_charges', '${c.description} ${c.amount}');
  }

  @override
  Future<void> addPayment(String dryerId, DryerPayment p) async {
    final u = _u(dryerId);
    u.payments.add(
      DryerPayment(
        id: _next('dpay'),
        planterRef: p.planterRef,
        paidOn: dayOf(p.paidOn),
        amount: money(p.amount),
        method: p.method,
        note: p.note,
      ),
    );
    _log(u, 'insert', 'dryer_payments', '${p.amount}');
  }

  @override
  Future<void> closeDay(
    String dryerId,
    DateTime day,
    AllocationMethod method, {
    Map<String, double>? custom,
  }) async {
    final u = _u(dryerId);
    _openDay(u, day);
    final book = _bookOf(u);
    final total = book.expensesIn(DayRange.day(day));
    final basis = method == AllocationMethod.custom
        ? (custom ?? const {})
        : book.basisFor(day, method);
    final parts = allocate(day, total, basis);
    u.days.add(
      DryerDay(
        day: dayOf(day),
        method: method,
        totalExpense: total,
        totalBasis: basis.values.fold<double>(0, (a, v) => a + v),
      ),
    );
    u.allocations.addAll(parts);
    _log(u, 'insert', 'dryer_days', '${isoDay(day)} ₹$total');
  }

  @override
  Future<void> reopenDay(String dryerId, DateTime day) async {
    final u = _u(dryerId);
    u.days.removeWhere((d) => dayOf(d.day) == dayOf(day));
    u.allocations.removeWhere((a) => dayOf(a.day) == dayOf(day));
    _log(u, 'delete', 'dryer_days', isoDay(day));
  }

  @override
  Future<List<DryerStaff>> staff(String dryerId) async =>
      List.of(_u(dryerId).staff);

  @override
  Future<void> addStaff(
    String dryerId,
    String name,
    String phone,
    DryerAccess role,
  ) async {
    final u = _u(dryerId);
    u.staff.add(
      DryerStaff(id: _next('ds'), name: name, phone: phone, role: role),
    );
    _log(u, 'insert', 'dryer_staff', '$name ${role.name}');
  }

  @override
  Future<void> removeStaff(String dryerId, String id) async {
    final u = _u(dryerId);
    u.staff.removeWhere((s) => s.id == id);
    _log(u, 'delete', 'dryer_staff', id);
  }

  @override
  Future<void> answerSlot(String slotId, bool accept) async {
    final i = _slots.indexWhere((s) => s.id == slotId);
    final s = _slots[i];
    _slots[i] = DryerSlot(
      id: s.id,
      dryerId: s.dryerId,
      dryerName: s.dryerName,
      planterName: s.planterName,
      planterPhone: s.planterPhone,
      day: s.day,
      approxKg: s.approxKg,
      note: s.note,
      status: accept ? 'accepted' : 'declined',
    );
  }

  @override
  Future<List<DryerAudit>> audit(String dryerId) async =>
      List.of(_u(dryerId).audit);

  @override
  Future<List<DryerListing>> finder(double? lat, double? lon) async {
    final list = [
      for (final u in _units.values)
        if (u.dryer.approved)
          DryerListing(
            dryer: u.dryer,
            contactPhone: u.dryer.phone,
            km: lat == null || lon == null
                ? null
                : _km(lat, lon, u.dryer.lat, u.dryer.lon),
          ),
    ];
    list.sort((a, b) => (a.km ?? 1e9).compareTo(b.km ?? 1e9));
    return list;
  }

  @override
  Future<void> requestSlot(
    Profile me,
    String dryerId, {
    required DateTime day,
    required double approxKg,
    String? note,
  }) async {
    final s = DryerSlot(
      id: _next('slot'),
      dryerId: dryerId,
      dryerName: _u(dryerId).dryer.name,
      planterName: me.name,
      planterPhone: me.phone,
      day: dayOf(day),
      approxKg: approxKg,
      note: note,
    );
    _slots.add(s);
    _slotPlanter[s.id] = me.id;
  }

  @override
  Future<List<DryerSlot>> mySlots(Profile me) async => [
    for (final s in _slots)
      if (_slotPlanter[s.id] == me.id) s,
  ];

  @override
  Future<List<DryerBook>> myDrying(Profile me) async {
    final out = <DryerBook>[];
    for (final u in _units.values) {
      // Demo: the sample account stands in for any planter login.
      final mine = u.planters
          .where(
            (p) =>
                p.phone != null &&
                (_phone10(p.phone!) == _phone10(me.phone) ||
                    p.phone == demoPlanterPhone),
          )
          .map((p) => p.id)
          .toSet();
      if (mine.isEmpty) continue;
      final b = _bookOf(u);
      out.add(
        DryerBook(
          dryer: u.dryer,
          planters: [
            for (final p in b.planters)
              if (mine.contains(p.id)) p,
          ],
          receipts: [
            for (final x in b.receipts)
              if (mine.contains(x.planterRef)) x,
          ],
          batches: [
            for (final x in b.batches)
              if (mine.contains(x.planterRef)) x,
          ],
          deliveries: [
            for (final x in b.deliveries)
              if (mine.contains(x.planterRef)) x,
          ],
          charges: [
            for (final x in b.charges)
              if (mine.contains(x.planterRef)) x,
          ],
          payments: [
            for (final x in b.payments)
              if (mine.contains(x.planterRef)) x,
          ],
        ),
      );
    }
    return out;
  }

  @override
  Future<List<Dryer>> pendingDryers() async => [
    for (final u in _units.values)
      if (!u.dryer.approved) u.dryer,
  ];

  @override
  Future<void> approveDryer(String id, bool approved) async {
    final u = _u(id);
    u.dryer = u.dryer.copyWith(approved: approved);
  }
}

String _phone10(String p) {
  final d = p.replaceAll(RegExp(r'\D'), '');
  return d.length <= 10 ? d : d.substring(d.length - 10);
}

double _km(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a =
      sin(dLat / 2) * sin(dLat / 2) +
      cos(rad(lat1)) * cos(rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  return 2 * r * asin(sqrt(a));
}

// ---------------------------------------------------------------------------
// Supabase
// ---------------------------------------------------------------------------

DateTime _date(Object? v) => DateTime.parse(v as String).toLocal();
double _num(Object? v) => (v as num).toDouble();
double? _numOrNull(Object? v) => (v as num?)?.toDouble();
List<String> _strs(Object? v) => [
  for (final x in (v as List?) ?? const []) '$x',
];

Dryer dryerFromRow(Map<String, dynamic> r) => Dryer(
  id: r['id'] as String,
  ownerId: r['owner_id'] as String? ?? '',
  name: r['name'] as String,
  place: r['place'] as String? ?? '',
  lat: _num(r['lat']),
  lon: _num(r['lon']),
  phone: r['phone'] as String?,
  capacityKg: _num(r['capacity_kg']),
  freeKg: _numOrNull(r['free_kg']) ?? 0,
  freeOn: r['free_on'] == null ? null : DateTime.parse(r['free_on'] as String),
  ratePerKg: _numOrNull(r['rate_per_kg']) ?? 12,
  methods: _strs(r['methods']),
  services: _strs(r['services']),
  hours: r['hours'] as String?,
  ratios: [
    for (final x in (r['ratios'] as List?) ?? const [5, 6])
      (x as num).toDouble(),
  ],
  allocation: allocationFromDb(r['allocation_method'] as String?),
  recoverExpenses: r['recover_expenses'] as bool? ?? false,
  approved: r['approved'] as bool? ?? false,
);

BatchStatus _status(String s) => BatchStatus.values.byName(s);

class SupabaseDryerRepository implements DryerRepository {
  SupabaseDryerRepository(this._db);
  final SupabaseClient _db;

  /// Weighing photo into bucket dryer-photos, under the uploader's folder.
  Future<String> _upload(String dryerId, Uint8List bytes, int i) async {
    final uid = _db.headers['x-act-as'] ?? _db.auth.currentUser?.id ?? 'anon';
    final path =
        '$uid/$dryerId/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
    await _db.storage
        .from('dryer-photos')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return _db.storage.from('dryer-photos').getPublicUrl(path);
  }

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<(Dryer, DryerAccess)?> myDryer(Profile me) async {
    final rows = await _db.rpc('my_dryer') as List;
    if (rows.isEmpty) return null;
    final r = rows.first as Map<String, dynamic>;
    final d = await _db
        .from('dryers')
        .select()
        .eq('id', r['dryer_id'] as String)
        .single();
    return (dryerFromRow(d), DryerAccess.values.byName(r['access'] as String));
  }

  Map<String, Object?> _row(Dryer d) => {
    'name': d.name,
    'place': d.place,
    'lat': d.lat,
    'lon': d.lon,
    'phone': d.phone,
    'capacity_kg': d.capacityKg,
    'free_kg': d.freeKg,
    'free_on': d.freeOn == null ? null : isoDay(d.freeOn!),
    'rate_per_kg': d.ratePerKg,
    'methods': d.methods,
    'services': d.services,
    'hours': d.hours,
    'ratios': d.ratios,
    'allocation_method': allocationDb(d.allocation),
    'recover_expenses': d.recoverExpenses,
  };

  @override
  Future<Dryer> saveDryer(Profile me, Dryer d) => _guard(() async {
    final row = d.id.isEmpty
        ? await _db
              .from('dryers')
              .insert({..._row(d), 'owner_id': me.id})
              .select()
              .single()
        : await _db
              .from('dryers')
              .update(_row(d))
              .eq('id', d.id)
              .select()
              .single();
    return dryerFromRow(row);
  });

  @override
  Future<void> setFreeSpace(String dryerId, double kg, DateTime day) => _guard(
    () => _db
        .from('dryers')
        .update({'free_kg': kg, 'free_on': isoDay(day)})
        .eq('id', dryerId),
  );

  @override
  Future<void> setRate(String dryerId, double rate, DateTime from) =>
      _guard(() async {
        await _db.from('dryer_rates').upsert({
          'dryer_id': dryerId,
          'processing': 'standard',
          'rate_per_kg': rate,
          'effective_from': isoDay(from),
        }, onConflict: 'dryer_id,processing,effective_from');
        if (!dayOf(from).isAfter(dayOf(DateTime.now()))) {
          await _db
              .from('dryers')
              .update({'rate_per_kg': rate})
              .eq('id', dryerId);
        }
      });

  @override
  Future<DryerBook> book(String dryerId) async {
    final results = await Future.wait([
      _db.from('dryers').select().eq('id', dryerId).single(),
      _db.from('dryer_planters').select().eq('dryer_id', dryerId).order('code'),
      _db
          .from('dryer_receipts')
          .select()
          .eq('dryer_id', dryerId)
          .order('receipt_no'),
      _db
          .from('dryer_batches')
          .select()
          .eq('dryer_id', dryerId)
          .order('batch_no'),
      _db
          .from('dryer_deliveries')
          .select()
          .eq('dryer_id', dryerId)
          .order('delivery_no'),
      _db.from('dryer_expenses').select().eq('dryer_id', dryerId).order('day'),
      _db.from('dryer_charges').select().eq('dryer_id', dryerId).order('day'),
      _db
          .from('dryer_payments')
          .select()
          .eq('dryer_id', dryerId)
          .order('paid_on'),
      _db.from('dryer_days').select().eq('dryer_id', dryerId),
      _db.from('dryer_allocations').select().eq('dryer_id', dryerId),
      _db
          .from('dryer_slots')
          .select()
          .eq('dryer_id', dryerId)
          .order('day', ascending: false)
          .limit(100),
    ]);
    List<Map<String, dynamic>> rows(int i) =>
        (results[i] as List).cast<Map<String, dynamic>>();
    final dryer = dryerFromRow(results[0] as Map<String, dynamic>);
    return DryerBook(
      dryer: dryer,
      planters: [for (final r in rows(1)) _planter(r)],
      receipts: [for (final r in rows(2)) _receipt(r)],
      batches: [for (final r in rows(3)) _batch(r)],
      deliveries: [for (final r in rows(4)) _delivery(r)],
      expenses: [
        for (final r in rows(5))
          DryerExpense(
            id: r['id'] as String,
            day: DateTime.parse(r['day'] as String),
            category: r['category'] as String,
            amount: _num(r['amount']),
            description: r['description'] as String?,
            method: r['method'] as String? ?? 'cash',
          ),
      ],
      charges: [
        for (final r in rows(6))
          DryerCharge(
            id: r['id'] as String,
            planterRef: r['planter_ref'] as String,
            day: DateTime.parse(r['day'] as String),
            description: r['description'] as String,
            amount: _num(r['amount']),
          ),
      ],
      payments: [for (final r in rows(7)) _payment(r)],
      days: [
        for (final r in rows(8))
          DryerDay(
            day: DateTime.parse(r['day'] as String),
            method: allocationFromDb(r['method'] as String?),
            totalExpense: _num(r['total_expense']),
            totalBasis: _num(r['total_basis']),
          ),
      ],
      allocations: [
        for (final r in rows(9))
          DryerAllocation(
            day: DateTime.parse(r['day'] as String),
            planterRef: r['planter_ref'] as String,
            basis: _num(r['basis']),
            sharePct: _num(r['share_pct']),
            amount: _num(r['amount']),
          ),
      ],
      slots: [for (final r in rows(10)) _slot(r, dryer.name)],
    );
  }

  DryerPlanter _planter(Map<String, dynamic> r) => DryerPlanter(
    id: r['id'] as String,
    code: r['code'] as String? ?? '',
    name: r['name'] as String,
    phone: r['phone'] as String?,
    address: r['address'] as String?,
    place: r['place'] as String?,
    openingBalance: _numOrNull(r['opening_balance']) ?? 0,
    active: r['active'] as bool? ?? true,
    linked: r['planter_id'] != null,
    createdAt: _date(r['created_at']),
  );

  DryerReceipt _receipt(Map<String, dynamic> r) => DryerReceipt(
    id: r['id'] as String,
    no: r['receipt_no'] as int,
    planterRef: r['planter_ref'] as String,
    receivedAt: _date(r['received_at']),
    greenKg: _num(r['green_kg']),
    bags: r['bags'] as int? ?? 1,
    bagWeights: [
      for (final x in (r['bag_weights'] as List?) ?? const [])
        (x as num).toDouble(),
    ],
    quality: r['quality'] as String?,
    moisture: _numOrNull(r['moisture']),
    processing: r['processing'] as String? ?? 'standard',
    labourRate: _num(r['labour_rate']),
    receivedBy: r['received_by'] as String?,
    remarks: r['remarks'] as String?,
    photos: [
      for (final u in (r['photos'] as List?) ?? const [])
        LotPhoto(url: u as String),
    ],
  );

  DryerBatch _batch(Map<String, dynamic> r) => DryerBatch(
    id: r['id'] as String,
    no: r['batch_no'] as int,
    receiptId: r['receipt_id'] as String,
    planterRef: r['planter_ref'] as String,
    greenKg: _num(r['green_kg']),
    ratio: _num(r['ratio']),
    method: r['method'] as String?,
    machineHours: _numOrNull(r['machine_hours']),
    status: _status(r['status'] as String),
    startedOn: r['started_on'] == null
        ? null
        : DateTime.parse(r['started_on'] as String),
    completedOn: r['completed_on'] == null
        ? null
        : DateTime.parse(r['completed_on'] as String),
    dryKg: _numOrNull(r['dry_kg']),
    remarks: r['remarks'] as String?,
    createdAt: _date(r['created_at']),
  );

  DryerDelivery _delivery(Map<String, dynamic> r) => DryerDelivery(
    id: r['id'] as String,
    no: r['delivery_no'] as int,
    batchId: r['batch_id'] as String,
    planterRef: r['planter_ref'] as String,
    dryKg: _num(r['dry_kg']),
    deliveredOn: DateTime.parse(r['delivered_on'] as String),
    bags: r['bags'] as int? ?? 1,
    deliveredBy: r['delivered_by'] as String?,
    receivedBy: r['received_by'] as String?,
    confirmed: r['confirmed'] as bool? ?? false,
  );

  DryerPayment _payment(Map<String, dynamic> r) => DryerPayment(
    id: r['id'] as String,
    planterRef: r['planter_ref'] as String,
    paidOn: DateTime.parse(r['paid_on'] as String),
    amount: _num(r['amount']),
    method: r['method'] as String? ?? 'cash',
    note: r['note'] as String?,
  );

  DryerSlot _slot(Map<String, dynamic> r, String? dryerName) => DryerSlot(
    id: r['id'] as String,
    dryerId: r['dryer_id'] as String,
    dryerName: dryerName,
    planterName: r['planter_name'] as String?,
    planterPhone: r['planter_phone'] as String?,
    day: DateTime.parse(r['day'] as String),
    approxKg: _num(r['approx_kg']),
    note: r['note'] as String?,
    status: r['status'] as String? ?? 'requested',
  );

  String _ref() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';

  @override
  Future<DryerPlanter> addPlanter(
    String dryerId, {
    required String name,
    String? phone,
    String? address,
    String? place,
    double openingBalance = 0,
  }) => _guard(() async {
    final r = await _db
        .from('dryer_planters')
        .insert({
          'dryer_id': dryerId,
          'name': name.trim(),
          'phone': phone,
          'address': address,
          'place': place,
          'opening_balance': openingBalance,
        })
        .select()
        .single();
    return _planter(r);
  });

  @override
  Future<DryerReceipt> addReceipt(
    String dryerId, {
    required String planterRef,
    required DateTime receivedAt,
    required double greenKg,
    required int bags,
    List<double> bagWeights = const [],
    String? quality,
    double? moisture,
    String? receivedBy,
    String? remarks,
    List<Uint8List> photos = const [],
  }) => _guard(() async {
    final urls = <String>[];
    for (var i = 0; i < photos.length; i++) {
      urls.add(await _upload(dryerId, photos[i], i));
    }
    final r = await _db
        .from('dryer_receipts')
        .insert({
          if (urls.isNotEmpty) 'photos': urls,
          'dryer_id': dryerId,
          'planter_ref': planterRef,
          'received_at': receivedAt.toUtc().toIso8601String(),
          'green_kg': greenKg,
          'bags': bags,
          if (bagWeights.isNotEmpty) 'bag_weights': bagWeights,
          'quality': quality,
          'moisture': moisture,
          'received_by': receivedBy,
          'remarks': remarks,
          'client_ref': _ref(),
        })
        .select()
        .single();
    return _receipt(r);
  });

  @override
  Future<DryerBatch> addBatch(
    String dryerId, {
    required DryerReceipt receipt,
    required double greenKg,
    required double ratio,
    String? method,
  }) => _guard(() async {
    final r = await _db
        .from('dryer_batches')
        .insert({
          'dryer_id': dryerId,
          'receipt_id': receipt.id,
          'planter_ref': receipt.planterRef,
          'green_kg': greenKg,
          'ratio': ratio,
          'method': method,
        })
        .select()
        .single();
    return _batch(r);
  });

  @override
  Future<void> updateBatch(DryerBatch b) => _guard(
    () => _db
        .from('dryer_batches')
        .update({
          'status': b.status.name,
          'dry_kg': b.dryKg,
          'machine_hours': b.machineHours,
          'remarks': b.remarks,
          if (b.startedOn != null) 'started_on': isoDay(b.startedOn!),
          if (b.completedOn != null) 'completed_on': isoDay(b.completedOn!),
        })
        .eq('id', b.id),
  );

  @override
  Future<DryerDelivery> addDelivery(
    String dryerId, {
    required DryerBatch batch,
    required double dryKg,
    required DateTime day,
    int bags = 1,
    String? deliveredBy,
    String? receivedBy,
  }) => _guard(() async {
    final r = await _db
        .from('dryer_deliveries')
        .insert({
          'dryer_id': dryerId,
          'batch_id': batch.id,
          'planter_ref': batch.planterRef,
          'dry_kg': dryKg,
          'delivered_on': isoDay(day),
          'bags': bags,
          'delivered_by': deliveredBy,
          'received_by': receivedBy,
          'client_ref': _ref(),
        })
        .select()
        .single();
    return _delivery(r);
  });

  @override
  Future<void> addExpense(String dryerId, DryerExpense e) => _guard(
    () => _db.from('dryer_expenses').insert({
      'dryer_id': dryerId,
      'day': isoDay(e.day),
      'category': e.category,
      'amount': e.amount,
      'description': e.description,
      'method': e.method,
      'client_ref': _ref(),
    }),
  );

  @override
  Future<void> deleteExpense(String dryerId, String id) =>
      _guard(() => _db.from('dryer_expenses').delete().eq('id', id));

  @override
  Future<void> addCharge(String dryerId, DryerCharge c) => _guard(
    () => _db.from('dryer_charges').insert({
      'dryer_id': dryerId,
      'planter_ref': c.planterRef,
      'day': isoDay(c.day),
      'description': c.description,
      'amount': c.amount,
    }),
  );

  @override
  Future<void> addPayment(String dryerId, DryerPayment p) => _guard(
    () => _db.from('dryer_payments').insert({
      'dryer_id': dryerId,
      'planter_ref': p.planterRef,
      'paid_on': isoDay(p.paidOn),
      'amount': p.amount,
      'method': p.method,
      'note': p.note,
      'client_ref': _ref(),
    }),
  );

  @override
  Future<void> closeDay(
    String dryerId,
    DateTime day,
    AllocationMethod method, {
    Map<String, double>? custom,
  }) => _guard(
    () => _db.rpc(
      'dryer_close_day',
      params: {
        'p_dryer': dryerId,
        'p_day': isoDay(day),
        'p_method': allocationDb(method),
        'p_custom': custom,
      },
    ),
  );

  @override
  Future<void> reopenDay(String dryerId, DateTime day) => _guard(
    () => _db.rpc(
      'dryer_reopen_day',
      params: {'p_dryer': dryerId, 'p_day': isoDay(day)},
    ),
  );

  @override
  Future<List<DryerStaff>> staff(String dryerId) async {
    final rows = await _db
        .from('dryer_staff')
        .select()
        .eq('dryer_id', dryerId)
        .order('created_at');
    return [
      for (final r in rows)
        DryerStaff(
          id: r['id'] as String,
          name: r['name'] as String,
          phone: r['phone'] as String,
          role: DryerAccess.values.byName(r['role'] as String),
          active: r['active'] as bool? ?? true,
        ),
    ];
  }

  @override
  Future<void> addStaff(
    String dryerId,
    String name,
    String phone,
    DryerAccess role,
  ) => _guard(
    () => _db.from('dryer_staff').insert({
      'dryer_id': dryerId,
      'name': name,
      'phone': phone,
      'role': role.name,
    }),
  );

  @override
  Future<void> removeStaff(String dryerId, String id) =>
      _guard(() => _db.from('dryer_staff').delete().eq('id', id));

  @override
  Future<void> answerSlot(String slotId, bool accept) => _guard(
    () => _db
        .from('dryer_slots')
        .update({'status': accept ? 'accepted' : 'declined'})
        .eq('id', slotId),
  );

  @override
  Future<List<DryerAudit>> audit(String dryerId) async {
    final rows = await _db
        .from('dryer_audit')
        .select('at, action, entity, new_row, old_row')
        .eq('dryer_id', dryerId)
        .order('at', ascending: false)
        .limit(200);
    return [
      for (final r in rows)
        DryerAudit(
          at: _date(r['at']),
          action: r['action'] as String,
          entity: r['entity'] as String,
          summary: _auditSummary(
            (r['new_row'] ?? r['old_row']) as Map<String, dynamic>?,
          ),
        ),
    ];
  }

  static String _auditSummary(Map<String, dynamic>? row) {
    if (row == null) return '';
    final parts = <String>[
      for (final k in [
        'receipt_no',
        'batch_no',
        'delivery_no',
        'name',
        'category',
        'status',
        'green_kg',
        'dry_kg',
        'amount',
        'day',
      ])
        if (row[k] != null) '$k: ${row[k]}',
    ];
    return parts.take(4).join(' · ');
  }

  @override
  Future<List<DryerListing>> finder(double? lat, double? lon) async {
    final rows = await _db.rpc(
      'dryer_finder',
      params: {'p_lat': lat, 'p_lon': lon},
    ) as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        DryerListing(
          dryer: dryerFromRow({...r, 'approved': true}),
          km: _numOrNull(r['km']),
          contactPhone: r['phone'] as String?,
        ),
    ];
  }

  @override
  Future<void> requestSlot(
    Profile me,
    String dryerId, {
    required DateTime day,
    required double approxKg,
    String? note,
  }) => _guard(
    () => _db.from('dryer_slots').insert({
      'dryer_id': dryerId,
      'day': isoDay(day),
      'approx_kg': approxKg,
      'note': note,
    }),
  );

  @override
  Future<List<DryerSlot>> mySlots(Profile me) async {
    final rows = await _db
        .from('dryer_slots')
        .select('*, dryers(name)')
        .eq('planter_id', me.id)
        .order('day', ascending: false)
        .limit(50);
    return [
      for (final r in rows)
        _slot(r, (r['dryers'] as Map<String, dynamic>?)?['name'] as String?),
    ];
  }

  @override
  Future<List<DryerBook>> myDrying(Profile me) async {
    final accounts = (await _db.from('dryer_planters').select('*, dryers(*)'))
        .cast<Map<String, dynamic>>();
    final out = <DryerBook>[];
    for (final a in accounts) {
      if (a['dryers'] == null) continue;
      // A unit owner or staff member can read every planter of the unit;
      // "My drying" shows only the accounts that belong to this user.
      final phone = a['phone'] as String?;
      final mine =
          a['planter_id'] == me.id ||
          (phone != null && _phone10(phone) == _phone10(me.phone));
      if (!mine) continue;
      final ref = a['id'] as String;
      final results = await Future.wait([
        _db
            .from('dryer_receipts')
            .select()
            .eq('planter_ref', ref)
            .order('receipt_no'),
        _db
            .from('dryer_batches')
            .select()
            .eq('planter_ref', ref)
            .order('batch_no'),
        _db
            .from('dryer_deliveries')
            .select()
            .eq('planter_ref', ref)
            .order('delivery_no'),
        _db
            .from('dryer_payments')
            .select()
            .eq('planter_ref', ref)
            .order('paid_on'),
        _db.from('dryer_charges').select().eq('planter_ref', ref).order('day'),
      ]);
      List<Map<String, dynamic>> rows(int i) =>
          (results[i] as List).cast<Map<String, dynamic>>();
      out.add(
        DryerBook(
          dryer: dryerFromRow(a['dryers'] as Map<String, dynamic>),
          planters: [_planter(a)],
          receipts: [for (final r in rows(0)) _receipt(r)],
          batches: [for (final r in rows(1)) _batch(r)],
          deliveries: [for (final r in rows(2)) _delivery(r)],
          payments: [for (final r in rows(3)) _payment(r)],
          charges: [
            for (final r in rows(4))
              DryerCharge(
                id: r['id'] as String,
                planterRef: r['planter_ref'] as String,
                day: DateTime.parse(r['day'] as String),
                description: r['description'] as String,
                amount: _num(r['amount']),
              ),
          ],
        ),
      );
    }
    return out;
  }

  @override
  Future<List<Dryer>> pendingDryers() async {
    final rows = await _db
        .from('dryers')
        .select()
        .eq('approved', false)
        .order('created_at');
    return [for (final r in rows) dryerFromRow(r)];
  }

  @override
  Future<void> approveDryer(String id, bool approved) => _guard(
    () => _db.from('dryers').update({'approved': approved}).eq('id', id),
  );
}
