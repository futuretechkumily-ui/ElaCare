import 'package:supabase_flutter/supabase_flutter.dart';

import 'staff.dart';

/// Monthly salary or daily wage (migration 0053).
enum PayType { month, day }

class StaffPay {
  const StaffPay({required this.type, required this.rate});
  final PayType type;

  /// Rupees a month, or a day.
  final double rate;
}

class StaffAdvance {
  const StaffAdvance({
    required this.id,
    required this.staffId,
    required this.day,
    required this.amount,
    this.note = '',
  });
  final String id;
  final String staffId;
  final DateTime day;
  final double amount;
  final String note;
}

enum PaidBy { cash, upi, bank }

/// One month's pay slip, as saved (a snapshot).
class PaySlip {
  const PaySlip({
    this.id,
    required this.staffId,
    required this.month,
    required this.type,
    required this.rate,
    required this.daysInMonth,
    this.present = 0,
    this.halfDays = 0,
    this.leaveDays = 0,
    this.offDays = 0,
    this.absentDays = 0,
    this.lateDays = 0,
    required this.paidDays,
    required this.gross,
    this.extra = 0,
    this.advances = 0,
    this.deduction = 0,
    this.note = '',
    this.paidOn,
    this.paidBy,
  });

  final String? id;
  final String staffId;

  /// First day of the month.
  final DateTime month;
  final PayType type;
  final double rate;
  final int daysInMonth;
  final double present;
  final int halfDays;
  final int leaveDays;
  final int offDays;
  final int absentDays;
  final int lateDays;

  /// Days paid for (the owner may change it).
  final double paidDays;
  final double gross;

  /// Bonus or overtime.
  final double extra;
  final double advances;
  final double deduction;
  final String note;
  final DateTime? paidOn;
  final PaidBy? paidBy;

  double get net => round2(gross + extra - advances - deduction);

  PaySlip copyWith({
    String? id,
    double? paidDays,
    double? extra,
    double? deduction,
    double? advances,
    String? note,
    DateTime? paidOn,
    PaidBy? paidBy,
  }) {
    final days = paidDays ?? this.paidDays;
    return PaySlip(
      id: id ?? this.id,
      staffId: staffId,
      month: month,
      type: type,
      rate: rate,
      daysInMonth: daysInMonth,
      present: present,
      halfDays: halfDays,
      leaveDays: leaveDays,
      offDays: offDays,
      absentDays: absentDays,
      lateDays: lateDays,
      paidDays: days,
      gross: grossPay(type, rate, days, daysInMonth),
      extra: extra ?? this.extra,
      advances: advances ?? this.advances,
      deduction: deduction ?? this.deduction,
      note: note ?? this.note,
      paidOn: paidOn ?? this.paidOn,
      paidBy: paidBy ?? this.paidBy,
    );
  }

  Map<String, dynamic> toRow() => {
    if (id != null) 'id': id,
    'staff_id': staffId,
    'month': _iso(month),
    'pay_type': type.name,
    'rate': rate,
    'days_in_month': daysInMonth,
    'present': present,
    'half_days': halfDays,
    'leave_days': leaveDays,
    'off_days': offDays,
    'absent_days': absentDays,
    'late_days': lateDays,
    'paid_days': paidDays,
    'gross': gross,
    'extra': extra,
    'advances': advances,
    'deduction': deduction,
    'net': net,
    'note': note.trim(),
    'paid_on': paidOn == null ? null : _iso(paidOn!),
    'paid_by': paidBy?.name,
  };

  factory PaySlip.fromRow(Map<String, dynamic> r) {
    double d(String k) => (r[k] as num?)?.toDouble() ?? 0;
    int i(String k) => (r[k] as num?)?.toInt() ?? 0;
    return PaySlip(
      id: r['id'] as String?,
      staffId: r['staff_id'] as String,
      month: DateTime.parse(r['month'] as String),
      type: PayType.values.asNameMap()[r['pay_type']] ?? PayType.month,
      rate: d('rate'),
      daysInMonth: i('days_in_month'),
      present: d('present'),
      halfDays: i('half_days'),
      leaveDays: i('leave_days'),
      offDays: i('off_days'),
      absentDays: i('absent_days'),
      lateDays: i('late_days'),
      paidDays: d('paid_days'),
      gross: d('gross'),
      extra: d('extra'),
      advances: d('advances'),
      deduction: d('deduction'),
      note: r['note'] as String? ?? '',
      paidOn: r['paid_on'] == null
          ? null
          : DateTime.parse(r['paid_on'] as String),
      paidBy: PaidBy.values.asNameMap()[r['paid_by']],
    );
  }
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

double round2(double v) => (v * 100).roundToDouble() / 100;

/// Pay for [paidDays]: a month's salary is shared over the days of the
/// month; a day's wage is paid per day.
/// Rounded to whole rupees.
double grossPay(PayType type, double rate, double paidDays, int daysInMonth) =>
    (type == PayType.month ? rate * paidDays / daysInMonth : rate * paidDays)
        .roundToDouble();

/// The first draft of a month's slip from attendance: worked days (a half
/// day counts 0.5) and, for a monthly salary, weekly offs and approved leave
/// are paid too. Advances given in the month are taken off.
PaySlip draftSlip({
  required String staffId,
  required DateTime month,
  required StaffPay pay,
  required MonthSummary s,
  required List<StaffAdvance> advances,
}) {
  final m = DateTime(month.year, month.month);
  final days = DateTime(m.year, m.month + 1, 0).day;
  final paid = pay.type == PayType.month
      ? (s.worked + s.off + s.leave).clamp(0, days).toDouble()
      : s.worked;
  final adv = round2(
    advances
        .where(
          (a) =>
              a.staffId == staffId &&
              a.day.year == m.year &&
              a.day.month == m.month,
        )
        .fold(0.0, (t, a) => t + a.amount),
  );
  return PaySlip(
    staffId: staffId,
    month: m,
    type: pay.type,
    rate: pay.rate,
    daysInMonth: days,
    present: s.present.toDouble(),
    halfDays: s.half,
    leaveDays: s.leave,
    offDays: s.off,
    absentDays: s.absent,
    lateDays: s.late,
    paidDays: paid,
    gross: grossPay(pay.type, pay.rate, paid, days),
    advances: adv,
  );
}

abstract class PayRepository {
  // Owner
  Future<Map<String, StaffPay>> pays(String ownerId);
  Future<void> savePay(String ownerId, String staffId, StaffPay pay);
  Future<List<StaffAdvance>> advances(String ownerId, DateTime month);
  Future<void> addAdvance(String ownerId, StaffAdvance a);
  Future<void> deleteAdvance(StaffAdvance a);
  Future<List<PaySlip>> slips(String ownerId, DateTime month);
  Future<PaySlip> saveSlip(String ownerId, PaySlip slip);

  // Staff
  Future<List<PaySlip>> mySlips(StaffJob job);
}

class DemoPayRepository implements PayRepository {
  final _pays = <String, StaffPay>{};
  final _advances = <StaffAdvance>[];
  final _slips = <String, PaySlip>{};
  var _n = 0;

  @override
  Future<Map<String, StaffPay>> pays(String ownerId) async => Map.of(_pays);

  @override
  Future<void> savePay(String ownerId, String staffId, StaffPay pay) async =>
      _pays[staffId] = pay;

  @override
  Future<List<StaffAdvance>> advances(String ownerId, DateTime month) async => [
    for (final a in _advances)
      if (a.day.year == month.year && a.day.month == month.month) a,
  ];

  @override
  Future<void> addAdvance(String ownerId, StaffAdvance a) async =>
      _advances.add(
        StaffAdvance(
          id: 'adv${++_n}',
          staffId: a.staffId,
          day: a.day,
          amount: a.amount,
          note: a.note,
        ),
      );

  @override
  Future<void> deleteAdvance(StaffAdvance a) async =>
      _advances.removeWhere((x) => x.id == a.id);

  @override
  Future<List<PaySlip>> slips(String ownerId, DateTime month) async => [
    for (final s in _slips.values)
      if (s.month.year == month.year && s.month.month == month.month) s,
  ];

  @override
  Future<PaySlip> saveSlip(String ownerId, PaySlip slip) async {
    final key = '${slip.staffId}/${slip.month.year}-${slip.month.month}';
    final saved = slip.copyWith(id: _slips[key]?.id ?? 'slip${++_n}');
    _slips[key] = saved;
    return saved;
  }

  @override
  Future<List<PaySlip>> mySlips(StaffJob job) async => [
    for (final s in _slips.values)
      if (s.staffId == job.staffId) s,
  ]..sort((a, b) => b.month.compareTo(a.month));
}

class SupabasePayRepository implements PayRepository {
  SupabasePayRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<Map<String, StaffPay>> pays(String ownerId) async {
    final rows = await _db.from('staff_pay').select().eq('owner_id', ownerId);
    return {
      for (final r in rows)
        r['staff_id'] as String: StaffPay(
          type: PayType.values.asNameMap()[r['pay_type']] ?? PayType.month,
          rate: (r['rate'] as num).toDouble(),
        ),
    };
  }

  @override
  Future<void> savePay(String ownerId, String staffId, StaffPay pay) =>
      _db.from('staff_pay').upsert({
        'staff_id': staffId,
        'owner_id': ownerId,
        'pay_type': pay.type.name,
        'rate': pay.rate,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

  @override
  Future<List<StaffAdvance>> advances(String ownerId, DateTime month) async {
    final from = DateTime(month.year, month.month);
    final to = DateTime(month.year, month.month + 1, 0);
    final rows = await _db
        .from('staff_advances')
        .select()
        .eq('owner_id', ownerId)
        .gte('day', _iso(from))
        .lte('day', _iso(to))
        .order('day');
    return [
      for (final r in rows)
        StaffAdvance(
          id: r['id'] as String,
          staffId: r['staff_id'] as String,
          day: DateTime.parse(r['day'] as String),
          amount: (r['amount'] as num).toDouble(),
          note: r['note'] as String? ?? '',
        ),
    ];
  }

  @override
  Future<void> addAdvance(String ownerId, StaffAdvance a) =>
      _db.from('staff_advances').insert({
        'staff_id': a.staffId,
        'owner_id': ownerId,
        'day': _iso(a.day),
        'amount': a.amount,
        'note': a.note.trim(),
      });

  @override
  Future<void> deleteAdvance(StaffAdvance a) =>
      _db.from('staff_advances').delete().eq('id', a.id);

  @override
  Future<List<PaySlip>> slips(String ownerId, DateTime month) async {
    final rows = await _db
        .from('staff_payslips')
        .select()
        .eq('owner_id', ownerId)
        .eq('month', _iso(DateTime(month.year, month.month)));
    return [for (final r in rows) PaySlip.fromRow(r)];
  }

  @override
  Future<PaySlip> saveSlip(String ownerId, PaySlip slip) async {
    final row = await _db
        .from('staff_payslips')
        .upsert({
          ...slip.toRow(),
          'owner_id': ownerId,
        }, onConflict: 'staff_id,month')
        .select()
        .single();
    return PaySlip.fromRow(row);
  }

  @override
  Future<List<PaySlip>> mySlips(StaffJob job) async {
    final rows = await _db
        .from('staff_payslips')
        .select()
        .eq('staff_id', job.staffId)
        .order('month', ascending: false)
        .limit(24);
    return [for (final r in rows) PaySlip.fromRow(r)];
  }
}
