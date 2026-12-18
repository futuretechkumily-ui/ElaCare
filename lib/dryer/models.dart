/// Cardamom drying unit (service business): models and the pure business
/// rules. The cardamom always belongs to the planter; the unit earns a
/// labour/service charge on GREEN kg received. See migration 0033.
library;

import '../market/models.dart' show LotPhoto;

/// Round money to paise.
double money(num v) => (v * 100).roundToDouble() / 100;

/// Round weights to grams.
double kg3(num v) => (v * 1000).roundToDouble() / 1000;

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

String isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Labour charge = green kg x rate (Rs/kg).
double labourCharge(double greenKg, double rate) => money(greenKg * rate);

/// Expected dry kg = green kg / ratio (5:1 -> ratio 5).
double expectedDry(double greenKg, double ratio) => kg3(greenKg / ratio);

/// Actual yield % = dry / green x 100.
double yieldPct(double greenKg, double dryKg) =>
    greenKg == 0 ? 0 : (dryKg / greenKg * 10000).roundToDouble() / 100;

/// Weight loss kg and %.
double weightLoss(double greenKg, double dryKg) => kg3(greenKg - dryKg);
double weightLossPct(double greenKg, double dryKg) => greenKg == 0
    ? 0
    : ((greenKg - dryKg) / greenKg * 10000).roundToDouble() / 100;

/// Ratio label: 5 -> "5:1", 5.5 -> "5.5:1".
String ratioLabel(double r) => '${r == r.roundToDouble() ? r.round() : r}:1';

enum BatchStatus { waiting, drying, partial, completed, ready, delivered }

enum AllocationMethod { greenKg, dryKg, machineHours, custom }

String allocationDb(AllocationMethod m) => switch (m) {
  AllocationMethod.greenKg => 'green_kg',
  AllocationMethod.dryKg => 'dry_kg',
  AllocationMethod.machineHours => 'machine_hours',
  AllocationMethod.custom => 'custom',
};

AllocationMethod allocationFromDb(String? s) => switch (s) {
  'dry_kg' => AllocationMethod.dryKg,
  'machine_hours' => AllocationMethod.machineHours,
  'custom' => AllocationMethod.custom,
  _ => AllocationMethod.greenKg,
};

const expenseCategories = [
  'electricity',
  'firewood',
  'fuel',
  'loading',
  'unloading',
  'transport',
  'maintenance',
  'repairs',
  'packing',
  'rent',
  'wages',
  'other',
];

const payMethods = ['cash', 'upi', 'bank', 'credit', 'cheque'];

/// Staff roles inside a unit. The owner has full access.
enum DryerAccess { owner, manager, entry, accountant }

extension DryerAccessX on DryerAccess {
  bool get canReceive => true;
  bool get canRunBatches =>
      this == DryerAccess.owner || this == DryerAccess.manager;
  bool get canMoney =>
      this == DryerAccess.owner ||
      this == DryerAccess.manager ||
      this == DryerAccess.accountant;
  bool get canPay =>
      this == DryerAccess.owner || this == DryerAccess.accountant;
  bool get isOwner => this == DryerAccess.owner;
}

class Dryer {
  const Dryer({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.place,
    required this.lat,
    required this.lon,
    required this.capacityKg,
    this.phone,
    this.freeKg = 0,
    this.freeOn,
    this.ratePerKg = 12,
    this.methods = const [],
    this.services = const [],
    this.hours,
    this.ratios = const [5, 6],
    this.allocation = AllocationMethod.greenKg,
    this.recoverExpenses = false,
    this.approved = false,
  });
  final String id;
  final String ownerId;
  final String name;
  final String place;
  final double lat;
  final double lon;
  final String? phone;
  final double capacityKg;
  final double freeKg;
  final DateTime? freeOn;
  final double ratePerKg;
  final List<String> methods;
  final List<String> services;
  final String? hours;
  final List<double> ratios;
  final AllocationMethod allocation;

  /// Jinu (2026-12-18): expenses are the unit's own cost by default.
  final bool recoverExpenses;
  final bool approved;

  /// Free space counts only for the day it was entered.
  double? freeToday(DateTime now) =>
      freeOn != null && dayOf(freeOn!) == dayOf(now) ? freeKg : null;

  Dryer copyWith({
    String? id,
    String? name,
    String? place,
    double? lat,
    double? lon,
    String? phone,
    double? capacityKg,
    double? freeKg,
    DateTime? freeOn,
    double? ratePerKg,
    List<String>? methods,
    List<String>? services,
    String? hours,
    List<double>? ratios,
    AllocationMethod? allocation,
    bool? recoverExpenses,
    bool? approved,
  }) => Dryer(
    id: id ?? this.id,
    ownerId: ownerId,
    name: name ?? this.name,
    place: place ?? this.place,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    phone: phone ?? this.phone,
    capacityKg: capacityKg ?? this.capacityKg,
    freeKg: freeKg ?? this.freeKg,
    freeOn: freeOn ?? this.freeOn,
    ratePerKg: ratePerKg ?? this.ratePerKg,
    methods: methods ?? this.methods,
    services: services ?? this.services,
    hours: hours ?? this.hours,
    ratios: ratios ?? this.ratios,
    allocation: allocation ?? this.allocation,
    recoverExpenses: recoverExpenses ?? this.recoverExpenses,
    approved: approved ?? this.approved,
  );
}

/// A unit as planters see it in the finder.
class DryerListing {
  const DryerListing({required this.dryer, this.km, this.contactPhone});
  final Dryer dryer;
  final double? km;
  final String? contactPhone;
}

class DryerPlanter {
  const DryerPlanter({
    required this.id,
    required this.code,
    required this.name,
    this.phone,
    this.address,
    this.place,
    this.openingBalance = 0,
    this.active = true,
    this.linked = false,
    required this.createdAt,
  });
  final String id;
  final String code;
  final String name;
  final String? phone;
  final String? address;
  final String? place;
  final double openingBalance;
  final bool active;

  /// Has an ElaCare planter login with this phone.
  final bool linked;
  final DateTime createdAt;
}

class DryerReceipt {
  const DryerReceipt({
    required this.id,
    required this.no,
    required this.planterRef,
    required this.receivedAt,
    required this.greenKg,
    required this.bags,
    this.bagWeights = const [],
    this.quality,
    this.moisture,
    this.processing = 'standard',
    required this.labourRate,
    this.receivedBy,
    this.remarks,
    this.photos = const [],
  });
  final String id;
  final int no;
  final String planterRef;
  final DateTime receivedAt;

  /// Weighing-scale photos (one load is often weighed in parts).
  final List<LotPhoto> photos;
  final double greenKg;
  final int bags;
  final List<double> bagWeights;
  final String? quality;
  final double? moisture;
  final String processing;

  /// Rate in force when received; never changes afterwards.
  final double labourRate;
  final String? receivedBy;
  final String? remarks;

  double get labour => labourCharge(greenKg, labourRate);
}

class DryerBatch {
  const DryerBatch({
    required this.id,
    required this.no,
    required this.receiptId,
    required this.planterRef,
    required this.greenKg,
    required this.ratio,
    this.method,
    this.machineHours,
    this.status = BatchStatus.waiting,
    this.startedOn,
    this.completedOn,
    this.dryKg,
    this.remarks,
    required this.createdAt,
  });
  final String id;
  final int no;
  final String receiptId;
  final String planterRef;
  final double greenKg;
  final double ratio;
  final String? method;
  final double? machineHours;
  final BatchStatus status;
  final DateTime? startedOn;
  final DateTime? completedOn;
  final double? dryKg;
  final String? remarks;
  final DateTime createdAt;

  double get expected => expectedDry(greenKg, ratio);
  double? get yieldPercent => dryKg == null ? null : yieldPct(greenKg, dryKg!);
  double? get loss => dryKg == null ? null : weightLoss(greenKg, dryKg!);
  double? get lossPercent =>
      dryKg == null ? null : weightLossPct(greenKg, dryKg!);
  double? get difference => dryKg == null ? null : kg3(dryKg! - expected);

  /// Drying on [day] (for expense allocation across multi-day batches).
  bool activeOn(DateTime day) {
    final s = startedOn;
    if (s == null) return false;
    final d = dayOf(day);
    return !dayOf(s).isAfter(d) &&
        (completedOn == null || !dayOf(completedOn!).isBefore(d));
  }

  DryerBatch copyWith({
    BatchStatus? status,
    double? dryKg,
    double? machineHours,
    DateTime? startedOn,
    DateTime? completedOn,
    String? remarks,
  }) => DryerBatch(
    id: id,
    no: no,
    receiptId: receiptId,
    planterRef: planterRef,
    greenKg: greenKg,
    ratio: ratio,
    method: method,
    machineHours: machineHours ?? this.machineHours,
    status: status ?? this.status,
    startedOn: startedOn ?? this.startedOn,
    completedOn: completedOn ?? this.completedOn,
    dryKg: dryKg ?? this.dryKg,
    remarks: remarks ?? this.remarks,
    createdAt: createdAt,
  );
}

class DryerDelivery {
  const DryerDelivery({
    required this.id,
    required this.no,
    required this.batchId,
    required this.planterRef,
    required this.dryKg,
    required this.deliveredOn,
    this.bags = 1,
    this.deliveredBy,
    this.receivedBy,
    this.confirmed = false,
  });
  final String id;
  final int no;
  final String batchId;
  final String planterRef;
  final double dryKg;
  final DateTime deliveredOn;
  final int bags;
  final String? deliveredBy;
  final String? receivedBy;
  final bool confirmed;
}

class DryerExpense {
  const DryerExpense({
    required this.id,
    required this.day,
    required this.category,
    required this.amount,
    this.description,
    this.method = 'cash',
  });
  final String id;
  final DateTime day;
  final String category;
  final double amount;
  final String? description;
  final String method;
}

class DryerCharge {
  const DryerCharge({
    required this.id,
    required this.planterRef,
    required this.day,
    required this.description,
    required this.amount,
  });
  final String id;
  final String planterRef;
  final DateTime day;
  final String description;
  final double amount;
}

class DryerPayment {
  const DryerPayment({
    required this.id,
    required this.planterRef,
    required this.paidOn,
    required this.amount,
    this.method = 'cash',
    this.note,
  });
  final String id;
  final String planterRef;
  final DateTime paidOn;
  final double amount;
  final String method;
  final String? note;
}

class DryerAllocation {
  const DryerAllocation({
    required this.day,
    required this.planterRef,
    required this.basis,
    required this.sharePct,
    required this.amount,
  });
  final DateTime day;
  final String planterRef;
  final double basis;
  final double sharePct;
  final double amount;
}

class DryerDay {
  const DryerDay({
    required this.day,
    required this.method,
    required this.totalExpense,
    required this.totalBasis,
  });
  final DateTime day;
  final AllocationMethod method;
  final double totalExpense;
  final double totalBasis;
}

class DryerSlot {
  const DryerSlot({
    required this.id,
    required this.dryerId,
    required this.day,
    required this.approxKg,
    this.dryerName,
    this.planterName,
    this.planterPhone,
    this.note,
    this.status = 'requested',
  });
  final String id;
  final String dryerId;
  final String? dryerName;
  final String? planterName;
  final String? planterPhone;
  final DateTime day;
  final double approxKg;
  final String? note;
  final String status;
}

class DryerStaff {
  const DryerStaff({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.active = true,
  });
  final String id;
  final String name;
  final String phone;
  final DryerAccess role;
  final bool active;
}

class DryerAudit {
  const DryerAudit({
    required this.at,
    required this.action,
    required this.entity,
    this.summary = '',
  });
  final DateTime at;
  final String action;
  final String entity;
  final String summary;
}

/// Splits one day's expenses by basis (green kg, dry kg, hours or %).
/// The last planter takes the rounding remainder so the parts add up.
List<DryerAllocation> allocate(
  DateTime day,
  double total,
  Map<String, double> basis,
) {
  final parts = basis.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) {
      final c = a.value.compareTo(b.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  final sum = parts.fold<double>(0, (a, e) => a + e.value);
  if (sum <= 0) return const [];
  var left = money(total);
  return [
    for (final (i, e) in parts.indexed)
      () {
        final amt = i == parts.length - 1
            ? money(left)
            : money(total * e.value / sum);
        left -= amt;
        return DryerAllocation(
          day: dayOf(day),
          planterRef: e.key,
          basis: e.value,
          sharePct: (e.value / sum * 1000000).roundToDouble() / 10000,
          amount: amt,
        );
      }(),
  ];
}
