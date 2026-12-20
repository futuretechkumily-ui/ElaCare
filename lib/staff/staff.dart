import 'dart:math' as math;
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../admin/admin.dart' show phone10;
import '../services/auth_service.dart';

// Store staff attendance (migration 0044). The owner keeps branches and
// staff; staff punch in/out with a selfie inside the branch circle.

/// Metres between two GPS points (same formula as geo_metres() in SQL).
double geoMetres(double lat1, double lon1, double lat2, double lon2) {
  double rad(double d) => d * math.pi / 180;
  final a =
      math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(rad(lon2 - lon1) / 2), 2);
  return 2 * 6371000 * math.asin(math.sqrt(a));
}

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parseDay(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// "09:30:00" -> 570 minutes.
int minutesOf(String hhmm) {
  final p = hhmm.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// 570 -> "09:30".
String hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// The time of day of [t] as "HH:MM".
String clockText(DateTime t) => hhmm(t.hour * 60 + t.minute);

class Branch {
  const Branch({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
    this.radiusM = 100,
  });
  final String id;
  final String name;
  final double lat;
  final double lon;
  final int radiusM;

  Branch copyWith({
    String? id,
    String? name,
    double? lat,
    double? lon,
    int? radiusM,
  }) => Branch(
    id: id ?? this.id,
    name: name ?? this.name,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    radiusM: radiusM ?? this.radiusM,
  );
}

/// Shift rules shared by [StaffMember] and [StaffJob].
mixin ShiftRules {
  int get shiftStart;
  int get shiftEnd;
  int get lateAfterMin;
  double get halfDayHours;

  /// 1 = Monday ... 7 = Sunday; null = works every day.
  int? get weeklyOff;
}

class StaffMember with ShiftRules {
  const StaffMember({
    required this.id,
    required this.name,
    required this.phone,
    this.branchId,
    this.shiftStart = 9 * 60,
    this.shiftEnd = 18 * 60,
    this.lateAfterMin = 10,
    this.halfDayHours = 4,
    this.weeklyOff,
    this.active = true,
  });
  final String id;
  final String name;

  /// 10 digits.
  final String phone;
  final String? branchId;
  @override
  final int shiftStart;
  @override
  final int shiftEnd;
  @override
  final int lateAfterMin;
  @override
  final double halfDayHours;
  @override
  final int? weeklyOff;
  final bool active;

  StaffMember copyWith({
    String? id,
    String? name,
    String? phone,
    String? branchId,
    int? shiftStart,
    int? shiftEnd,
    int? lateAfterMin,
    double? halfDayHours,
    int? weeklyOff,
    bool clearWeeklyOff = false,
    bool? active,
  }) => StaffMember(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    branchId: branchId ?? this.branchId,
    shiftStart: shiftStart ?? this.shiftStart,
    shiftEnd: shiftEnd ?? this.shiftEnd,
    lateAfterMin: lateAfterMin ?? this.lateAfterMin,
    halfDayHours: halfDayHours ?? this.halfDayHours,
    weeklyOff: clearWeeklyOff ? null : (weeklyOff ?? this.weeklyOff),
    active: active ?? this.active,
  );

  static StaffMember fromRow(Map<String, dynamic> r) => StaffMember(
    id: r['id'] as String,
    name: r['name'] as String,
    phone: r['phone'] as String,
    branchId: r['branch_id'] as String?,
    shiftStart: minutesOf(r['shift_start'] as String),
    shiftEnd: minutesOf(r['shift_end'] as String),
    lateAfterMin: (r['late_after_min'] as num).toInt(),
    halfDayHours: (r['half_day_hours'] as num).toDouble(),
    weeklyOff: (r['weekly_off'] as num?)?.toInt(),
    active: r['active'] != false,
  );

  Map<String, dynamic> toRow() => {
    'name': name.trim(),
    'phone': phone10(phone),
    'branch_id': branchId,
    'shift_start': hhmm(shiftStart),
    'shift_end': hhmm(shiftEnd),
    'late_after_min': lateAfterMin,
    'half_day_hours': halfDayHours,
    'weekly_off': weeklyOff,
    'active': active,
  };
}

/// Where I work, as staff (from my_staff_jobs()).
class StaffJob with ShiftRules {
  const StaffJob({
    required this.staffId,
    required this.ownerId,
    required this.storeName,
    required this.staffName,
    this.branchId,
    this.branchName,
    this.lat,
    this.lon,
    this.radiusM = 100,
    this.shiftStart = 9 * 60,
    this.shiftEnd = 18 * 60,
    this.lateAfterMin = 10,
    this.halfDayHours = 4,
    this.weeklyOff,
  });
  final String staffId;
  final String ownerId;
  final String storeName;
  final String staffName;
  final String? branchId;
  final String? branchName;
  final double? lat;
  final double? lon;
  final int radiusM;
  @override
  final int shiftStart;
  @override
  final int shiftEnd;
  @override
  final int lateAfterMin;
  @override
  final double halfDayHours;
  @override
  final int? weeklyOff;
}

class Punch {
  const Punch({
    required this.id,
    required this.staffId,
    required this.kind,
    required this.at,
    this.distanceM,
    this.selfiePath,
    this.late = false,
    this.byOwner = false,
    this.note,
  });
  final String id;
  final String staffId;

  /// 'in' or 'out'.
  final String kind;
  final DateTime at;
  final int? distanceM;
  final String? selfiePath;
  final bool late;
  final bool byOwner;
  final String? note;

  bool get isIn => kind == 'in';
  DateTime get day => _dayOnly(at);

  static Punch fromRow(Map<String, dynamic> r) => Punch(
    id: r['id'] as String,
    staffId: r['staff_id'] as String,
    kind: r['kind'] as String,
    at: DateTime.parse(r['at'] as String).toLocal(),
    distanceM: (r['distance_m'] as num?)?.toInt(),
    selfiePath: r['selfie_path'] as String?,
    late: r['late'] == true,
    byOwner: r['by_owner'] == true,
    note: r['note'] as String?,
  );
}

/// Owner's correction for one day.
const markStatuses = ['present', 'half', 'absent', 'leave', 'off'];

class DayMark {
  const DayMark({
    required this.staffId,
    required this.day,
    required this.status,
    this.note,
  });
  final String staffId;
  final DateTime day;
  final String status;
  final String? note;
}

const leaveKinds = ['casual', 'sick', 'other'];

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.staffId,
    required this.from,
    required this.to,
    this.kind = 'casual',
    this.reason,
    this.status = 'pending',
    this.ownerNote,
    this.staffName,
  });
  final String id;
  final String staffId;
  final DateTime from;
  final DateTime to;
  final String kind;
  final String? reason;

  /// pending / approved / rejected.
  final String status;
  final String? ownerNote;
  final String? staffName;

  int get days => to.difference(from).inDays + 1;
  bool covers(DateTime d) {
    final x = _dayOnly(d);
    return !x.isBefore(from) && !x.isAfter(to);
  }

  LeaveRequest decided(bool ok, String? note) => LeaveRequest(
    id: id,
    staffId: staffId,
    from: from,
    to: to,
    kind: kind,
    reason: reason,
    status: ok ? 'approved' : 'rejected',
    ownerNote: note,
    staffName: staffName,
  );

  static LeaveRequest fromRow(Map<String, dynamic> r) => LeaveRequest(
    id: r['id'] as String,
    staffId: r['staff_id'] as String,
    from: _parseDay(r['from_day'] as String),
    to: _parseDay(r['to_day'] as String),
    kind: (r['kind'] as String?) ?? 'casual',
    reason: r['reason'] as String?,
    status: (r['status'] as String?) ?? 'pending',
    ownerNote: r['owner_note'] as String?,
    staffName: (r['store_staff'] as Map?)?['name'] as String?,
  );
}

class StaffNotice {
  const StaffNotice({
    required this.id,
    required this.body,
    required this.createdAt,
    this.branchId,
  });
  final String id;
  final String body;
  final DateTime createdAt;
  final String? branchId;
}

/// What a day looks like for one person.
enum DayStatus { present, half, absent, leave, off, working, notYet, future }

class DayInfo {
  const DayInfo({
    required this.status,
    this.late = false,
    this.firstIn,
    this.lastOut,
    this.minutes = 0,
    this.missingOut = false,
    this.marked = false,
  });
  final DayStatus status;
  final bool late;
  final DateTime? firstIn;
  final DateTime? lastOut;

  /// Worked minutes (in -> out pairs).
  final int minutes;

  /// Punched in on a past day and never out.
  final bool missingOut;

  /// The owner set this day by hand.
  final bool marked;
}

/// One day of one person: owner's mark first, then approved leave,
/// weekly off and punches.
DayInfo dayInfo({
  required ShiftRules shift,
  required DateTime day,
  required List<Punch> punches,
  required DateTime now,
  DayMark? mark,
  bool onLeave = false,
}) {
  final d = _dayOnly(day);
  final today = _dayOnly(now);
  final list = [
    for (final p in punches)
      if (p.day == d) p,
  ]..sort((a, b) => a.at.compareTo(b.at));
  DateTime? firstIn, lastOut, openIn;
  var minutes = 0;
  for (final p in list) {
    if (p.isIn) {
      firstIn ??= p.at;
      openIn ??= p.at;
    } else if (openIn != null) {
      minutes += p.at.difference(openIn).inMinutes;
      lastOut = p.at;
      openIn = null;
    }
  }
  final late =
      firstIn != null &&
      firstIn.hour * 60 + firstIn.minute >
          shift.shiftStart + shift.lateAfterMin;
  if (mark != null) {
    final s = switch (mark.status) {
      'half' => DayStatus.half,
      'absent' => DayStatus.absent,
      'leave' => DayStatus.leave,
      'off' => DayStatus.off,
      _ => DayStatus.present,
    };
    return DayInfo(
      status: s,
      late: late && s != DayStatus.absent,
      firstIn: firstIn,
      lastOut: lastOut,
      minutes: minutes,
      marked: true,
    );
  }
  if (list.isEmpty) {
    if (onLeave) return const DayInfo(status: DayStatus.leave);
    if (d.isAfter(today)) return const DayInfo(status: DayStatus.future);
    if (shift.weeklyOff == d.weekday) {
      return const DayInfo(status: DayStatus.off);
    }
    if (d == today) return const DayInfo(status: DayStatus.notYet);
    return const DayInfo(status: DayStatus.absent);
  }
  final open = openIn != null;
  if (d == today && open) {
    return DayInfo(
      status: DayStatus.working,
      late: late,
      firstIn: firstIn,
      lastOut: lastOut,
      minutes: minutes + now.difference(openIn).inMinutes,
    );
  }
  final half = !open && minutes < shift.halfDayHours * 60 && d != today;
  return DayInfo(
    status: half ? DayStatus.half : DayStatus.present,
    late: late,
    firstIn: firstIn,
    lastOut: lastOut,
    minutes: minutes,
    missingOut: open && d != today,
  );
}

/// Counts for one person in one month (days up to today).
class MonthSummary {
  int present = 0;
  int half = 0;
  int absent = 0;
  int leave = 0;
  int off = 0;
  int late = 0;
  int minutes = 0;
  int missingOut = 0;

  /// Present + half days counted as 0.5.
  double get worked => present + half / 2;
}

MonthSummary monthSummary({
  required ShiftRules shift,
  required DateTime month,
  required List<Punch> punches,
  required List<DayMark> marks,
  required List<LeaveRequest> leaves,
  required DateTime now,
}) {
  final s = MonthSummary();
  final days = DateTime(month.year, month.month + 1, 0).day;
  for (var i = 1; i <= days; i++) {
    final d = DateTime(month.year, month.month, i);
    final info = dayInfo(
      shift: shift,
      day: d,
      punches: punches,
      now: now,
      mark: marks.where((m) => m.day == d).firstOrNull,
      onLeave: leaves.any((l) => l.status == 'approved' && l.covers(d)),
    );
    switch (info.status) {
      case DayStatus.present || DayStatus.working:
        s.present++;
      case DayStatus.half:
        s.half++;
      case DayStatus.absent:
        s.absent++;
      case DayStatus.leave:
        s.leave++;
      case DayStatus.off:
        s.off++;
      case DayStatus.notYet || DayStatus.future:
        break;
    }
    if (info.late) s.late++;
    if (info.missingOut) s.missingOut++;
    s.minutes += info.minutes;
  }
  return s;
}

/// "7 h 30 m".
String hoursText(int minutes) => minutes % 60 == 0
    ? '${minutes ~/ 60} h'
    : '${minutes ~/ 60} h ${minutes % 60} m';

class StaffException implements Exception {
  const StaffException(this.code, {this.distance});
  final String code;

  /// For too_far: metres from the branch.
  final int? distance;
  @override
  String toString() => code;
}

const _codes = [
  'not_staff',
  'no_branch',
  'no_location',
  'selfie_needed',
  'too_far',
  'already_in',
  'not_in',
  'punch_limit',
  'staff_limit',
  'branch_limit',
  'own_phone',
  'bad_branch',
  'bad_days',
  'leave_limit',
  'not_owner',
  'future',
];

Object mapStaffError(Object e) {
  final text = e is PostgrestException ? e.message : '$e';
  if (e is PostgrestException && e.code == '23505') {
    return const StaffException('dup_phone');
  }
  for (final c in _codes) {
    if (text.contains(c)) {
      int? dist;
      if (c == 'too_far') {
        dist = int.tryParse(
          RegExp(r'too_far (\d+)').firstMatch(text)?[1] ?? '',
        );
      }
      return StaffException(c, distance: dist);
    }
  }
  return e;
}

class PunchResult {
  const PunchResult({required this.late, required this.distance});
  final bool late;
  final int distance;
}

abstract class StaffRepository {
  // Owner
  Future<List<Branch>> branches(Profile owner);
  Future<Branch> saveBranch(Profile owner, Branch b);
  Future<void> deleteBranch(Branch b);
  Future<List<StaffMember>> staff(Profile owner);
  Future<StaffMember> saveStaff(Profile owner, StaffMember s);
  Future<List<Punch>> punches(Profile owner, DateTime from, DateTime to);
  Future<void> addPunch(
    Profile owner,
    String staffId,
    String kind,
    DateTime at, {
    String? note,
  });
  Future<List<DayMark>> marks(Profile owner, DateTime from, DateTime to);

  /// [status] null clears the mark.
  Future<void> setMark(
    Profile owner,
    String staffId,
    DateTime day,
    String? status, {
    String? note,
  });
  Future<List<LeaveRequest>> leaves(Profile owner);
  Future<void> decideLeave(LeaveRequest l, bool ok, {String? note});
  Future<List<StaffNotice>> notices(Profile owner);
  Future<void> addNotice(Profile owner, String body, {String? branchId});
  Future<void> deleteNotice(StaffNotice n);

  /// Short-lived link to a selfie (null in the demo).
  Future<String?> selfieUrl(String path);

  // Staff
  Future<List<StaffJob>> myJobs(Profile me);
  Future<PunchResult> punch(
    Profile me,
    StaffJob job,
    String kind, {
    required double lat,
    required double lon,
    double? accuracy,
    required Uint8List selfie,
  });
  Future<List<Punch>> myPunches(StaffJob job, DateTime from, DateTime to);
  Future<List<DayMark>> myMarks(StaffJob job, DateTime from, DateTime to);
  Future<List<LeaveRequest>> myLeaves(StaffJob job);
  Future<void> requestLeave(
    StaffJob job,
    DateTime from,
    DateTime to,
    String kind,
    String reason,
  );
  Future<List<StaffNotice>> myNotices(StaffJob job);
}

/// In-memory store for the demo and tests. One instance holds every owner.
class DemoStaffRepository implements StaffRepository {
  DemoStaffRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  int _next = 1;
  String _id(String p) => '$p${_next++}';

  final Map<String, String> _branchOwner = {};
  final Map<String, Branch> _branches = {};
  final Map<String, String> _staffOwner = {};
  final Map<String, StaffMember> _staff = {};
  final List<Punch> _punches = [];
  final List<DayMark> _marks = [];
  final List<LeaveRequest> _leaves = [];
  final Map<String, (String, StaffNotice)> _notices = {};

  /// Owner name per owner id (shown to staff as the store name).
  final Map<String, String> _ownerNames = {};

  @override
  Future<List<Branch>> branches(Profile owner) async => [
    for (final e in _branches.entries)
      if (_branchOwner[e.key] == owner.id) e.value,
  ];

  @override
  Future<Branch> saveBranch(Profile owner, Branch b) async {
    _ownerNames[owner.id] = owner.name;
    if (b.id.isEmpty) {
      if ((await branches(owner)).length >= 20) {
        throw const StaffException('branch_limit');
      }
      final saved = b.copyWith(id: _id('b'));
      _branches[saved.id] = saved;
      _branchOwner[saved.id] = owner.id;
      return saved;
    }
    _branches[b.id] = b;
    return b;
  }

  @override
  Future<void> deleteBranch(Branch b) async {
    _branches.remove(b.id);
    for (final e in _staff.entries.toList()) {
      if (e.value.branchId == b.id) {
        _staff[e.key] = StaffMember(
          id: e.value.id,
          name: e.value.name,
          phone: e.value.phone,
          shiftStart: e.value.shiftStart,
          shiftEnd: e.value.shiftEnd,
          lateAfterMin: e.value.lateAfterMin,
          halfDayHours: e.value.halfDayHours,
          weeklyOff: e.value.weeklyOff,
          active: e.value.active,
        );
      }
    }
  }

  @override
  Future<List<StaffMember>> staff(Profile owner) async => [
    for (final e in _staff.entries)
      if (_staffOwner[e.key] == owner.id) e.value,
  ]..sort((a, b) => a.name.compareTo(b.name));

  @override
  Future<StaffMember> saveStaff(Profile owner, StaffMember s) async {
    _ownerNames[owner.id] = owner.name;
    final phone = phone10(s.phone);
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone)) {
      throw const StaffException('bad_phone');
    }
    if (phone == phone10(owner.phone)) throw const StaffException('own_phone');
    final mine = await staff(owner);
    if (mine.any((x) => x.phone == phone && x.id != s.id)) {
      throw const StaffException('dup_phone');
    }
    if (s.id.isEmpty && mine.length >= 100) {
      throw const StaffException('staff_limit');
    }
    final saved = s.copyWith(id: s.id.isEmpty ? _id('s') : s.id, phone: phone);
    _staff[saved.id] = saved;
    _staffOwner[saved.id] = owner.id;
    return saved;
  }

  bool _inRange(DateTime d, DateTime from, DateTime to) =>
      !d.isBefore(_dayOnly(from)) && !d.isAfter(_dayOnly(to));

  @override
  Future<List<Punch>> punches(
    Profile owner,
    DateTime from,
    DateTime to,
  ) async => [
    for (final p in _punches)
      if (_staffOwner[p.staffId] == owner.id && _inRange(p.day, from, to)) p,
  ];

  @override
  Future<void> addPunch(
    Profile owner,
    String staffId,
    String kind,
    DateTime at, {
    String? note,
  }) async {
    if (_staffOwner[staffId] != owner.id) {
      throw const StaffException('not_owner');
    }
    if (at.isAfter(_clock().add(const Duration(minutes: 5)))) {
      throw const StaffException('future');
    }
    _punches.add(
      Punch(
        id: _id('p'),
        staffId: staffId,
        kind: kind,
        at: at,
        byOwner: true,
        note: note,
      ),
    );
  }

  @override
  Future<List<DayMark>> marks(
    Profile owner,
    DateTime from,
    DateTime to,
  ) async => [
    for (final m in _marks)
      if (_staffOwner[m.staffId] == owner.id && _inRange(m.day, from, to)) m,
  ];

  @override
  Future<void> setMark(
    Profile owner,
    String staffId,
    DateTime day,
    String? status, {
    String? note,
  }) async {
    if (_staffOwner[staffId] != owner.id) {
      throw const StaffException('not_owner');
    }
    final d = _dayOnly(day);
    _marks.removeWhere((m) => m.staffId == staffId && m.day == d);
    if (status != null) {
      _marks.add(DayMark(staffId: staffId, day: d, status: status, note: note));
    }
  }

  @override
  Future<List<LeaveRequest>> leaves(Profile owner) async => [
    for (final l in _leaves)
      if (_staffOwner[l.staffId] == owner.id)
        LeaveRequest(
          id: l.id,
          staffId: l.staffId,
          from: l.from,
          to: l.to,
          kind: l.kind,
          reason: l.reason,
          status: l.status,
          ownerNote: l.ownerNote,
          staffName: _staff[l.staffId]?.name,
        ),
  ];

  @override
  Future<void> decideLeave(LeaveRequest l, bool ok, {String? note}) async {
    final i = _leaves.indexWhere((x) => x.id == l.id);
    if (i >= 0) _leaves[i] = _leaves[i].decided(ok, note);
  }

  @override
  Future<List<StaffNotice>> notices(Profile owner) async => [
    for (final e in _notices.values)
      if (e.$1 == owner.id) e.$2,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> addNotice(Profile owner, String body, {String? branchId}) async {
    final n = StaffNotice(
      id: _id('n'),
      body: body.trim(),
      createdAt: _clock(),
      branchId: branchId,
    );
    _notices[n.id] = (owner.id, n);
  }

  @override
  Future<void> deleteNotice(StaffNotice n) async => _notices.remove(n.id);

  @override
  Future<String?> selfieUrl(String path) async => null;

  @override
  Future<List<StaffJob>> myJobs(Profile me) async {
    final phone = phone10(me.phone);
    return [
      for (final s in _staff.values)
        if (s.phone == phone && s.active) _job(s),
    ];
  }

  StaffJob _job(StaffMember s) {
    final b = s.branchId == null ? null : _branches[s.branchId];
    return StaffJob(
      staffId: s.id,
      ownerId: _staffOwner[s.id]!,
      storeName: _ownerNames[_staffOwner[s.id]] ?? 'Store',
      staffName: s.name,
      branchId: b?.id,
      branchName: b?.name,
      lat: b?.lat,
      lon: b?.lon,
      radiusM: b?.radiusM ?? 100,
      shiftStart: s.shiftStart,
      shiftEnd: s.shiftEnd,
      lateAfterMin: s.lateAfterMin,
      halfDayHours: s.halfDayHours,
      weeklyOff: s.weeklyOff,
    );
  }

  @override
  Future<PunchResult> punch(
    Profile me,
    StaffJob job,
    String kind, {
    required double lat,
    required double lon,
    double? accuracy,
    required Uint8List selfie,
  }) async {
    final s = _staff[job.staffId];
    if (s == null || !s.active || s.phone != phone10(me.phone)) {
      throw const StaffException('not_staff');
    }
    final b = s.branchId == null ? null : _branches[s.branchId];
    if (b == null) throw const StaffException('no_branch');
    if (selfie.isEmpty) throw const StaffException('selfie_needed');
    final dist = geoMetres(b.lat, b.lon, lat, lon);
    final forgiven = math.min(math.max(accuracy ?? 0, 0), 50);
    if (dist - forgiven > b.radiusM) {
      throw StaffException('too_far', distance: dist.round());
    }
    final now = _clock();
    final today = [
      for (final p in _punches)
        if (p.staffId == s.id && p.day == _dayOnly(now)) p,
    ]..sort((a, c) => a.at.compareTo(c.at));
    final last = today.isEmpty ? null : today.last.kind;
    if (kind == 'in' && last == 'in') throw const StaffException('already_in');
    if (kind == 'out' && last != 'in') throw const StaffException('not_in');
    if (today.length >= 12) throw const StaffException('punch_limit');
    final late =
        kind == 'in' &&
        last == null &&
        now.hour * 60 + now.minute > s.shiftStart + s.lateAfterMin;
    _punches.add(
      Punch(
        id: _id('p'),
        staffId: s.id,
        kind: kind,
        at: now,
        distanceM: dist.round(),
        selfiePath: '${s.id}/${now.millisecondsSinceEpoch}.jpg',
        late: late,
      ),
    );
    return PunchResult(late: late, distance: dist.round());
  }

  @override
  Future<List<Punch>> myPunches(
    StaffJob job,
    DateTime from,
    DateTime to,
  ) async => [
    for (final p in _punches)
      if (p.staffId == job.staffId && _inRange(p.day, from, to)) p,
  ];

  @override
  Future<List<DayMark>> myMarks(
    StaffJob job,
    DateTime from,
    DateTime to,
  ) async => [
    for (final m in _marks)
      if (m.staffId == job.staffId && _inRange(m.day, from, to)) m,
  ];

  @override
  Future<List<LeaveRequest>> myLeaves(StaffJob job) async => [
    for (final l in _leaves)
      if (l.staffId == job.staffId) l,
  ];

  @override
  Future<void> requestLeave(
    StaffJob job,
    DateTime from,
    DateTime to,
    String kind,
    String reason,
  ) async {
    final f = _dayOnly(from), t = _dayOnly(to);
    if (t.isBefore(f) || t.difference(f).inDays > 30) {
      throw const StaffException('bad_days');
    }
    if (_leaves
            .where((l) => l.staffId == job.staffId && l.status == 'pending')
            .length >=
        5) {
      throw const StaffException('leave_limit');
    }
    _leaves.add(
      LeaveRequest(
        id: _id('l'),
        staffId: job.staffId,
        from: f,
        to: t,
        kind: kind,
        reason: reason.trim().isEmpty ? null : reason.trim(),
      ),
    );
  }

  @override
  Future<List<StaffNotice>> myNotices(StaffJob job) async {
    final s = _staff[job.staffId];
    return [
      for (final e in _notices.values)
        if (e.$1 == job.ownerId &&
            (e.$2.branchId == null || e.$2.branchId == s?.branchId))
          e.$2,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}

class SupabaseStaffRepository implements StaffRepository {
  SupabaseStaffRepository(this._db);
  final SupabaseClient _db;

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      throw mapStaffError(e);
    }
  }

  static Branch _branch(Map<String, dynamic> r) => Branch(
    id: r['id'] as String,
    name: r['name'] as String,
    lat: (r['lat'] as num).toDouble(),
    lon: (r['lon'] as num).toDouble(),
    radiusM: (r['radius_m'] as num).toInt(),
  );

  @override
  Future<List<Branch>> branches(Profile owner) async {
    final rows = await _db
        .from('store_branches')
        .select()
        .eq('owner_id', owner.id)
        .order('created_at');
    return [for (final r in rows) _branch(r)];
  }

  @override
  Future<Branch> saveBranch(Profile owner, Branch b) => _call(() async {
    final row = {
      'name': b.name.trim(),
      'lat': b.lat,
      'lon': b.lon,
      'radius_m': b.radiusM,
    };
    final r = b.id.isEmpty
        ? await _db
              .from('store_branches')
              .insert({...row, 'owner_id': owner.id})
              .select()
              .single()
        : await _db
              .from('store_branches')
              .update(row)
              .eq('id', b.id)
              .select()
              .single();
    return _branch(r);
  });

  @override
  Future<void> deleteBranch(Branch b) =>
      _call(() => _db.from('store_branches').delete().eq('id', b.id));

  @override
  Future<List<StaffMember>> staff(Profile owner) async {
    final rows = await _db
        .from('store_staff')
        .select()
        .eq('owner_id', owner.id)
        .order('name');
    return [for (final r in rows) StaffMember.fromRow(r)];
  }

  @override
  Future<StaffMember> saveStaff(Profile owner, StaffMember s) =>
      _call(() async {
        final phone = phone10(s.phone);
        if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone)) {
          throw const StaffException('bad_phone');
        }
        final r = s.id.isEmpty
            ? await _db
                  .from('store_staff')
                  .insert({...s.toRow(), 'owner_id': owner.id})
                  .select()
                  .single()
            : await _db
                  .from('store_staff')
                  .update(s.toRow())
                  .eq('id', s.id)
                  .select()
                  .single();
        return StaffMember.fromRow(r);
      });

  @override
  Future<List<Punch>> punches(Profile owner, DateTime from, DateTime to) async {
    final rows = await _db
        .from('staff_punches')
        .select()
        .eq('owner_id', owner.id)
        .gte('day', _iso(from))
        .lte('day', _iso(to))
        .order('at')
        .limit(5000);
    return [for (final r in rows) Punch.fromRow(r)];
  }

  @override
  Future<void> addPunch(
    Profile owner,
    String staffId,
    String kind,
    DateTime at, {
    String? note,
  }) => _call(
    () => _db.rpc(
      'owner_add_punch',
      params: {
        'p_staff': staffId,
        'p_kind': kind,
        'p_at': at.toUtc().toIso8601String(),
        'p_note': note,
      },
    ),
  );

  static DayMark _mark(Map<String, dynamic> r) => DayMark(
    staffId: r['staff_id'] as String,
    day: _parseDay(r['day'] as String),
    status: r['status'] as String,
    note: r['note'] as String?,
  );

  @override
  Future<List<DayMark>> marks(Profile owner, DateTime from, DateTime to) async {
    final rows = await _db
        .from('staff_day_marks')
        .select()
        .eq('owner_id', owner.id)
        .gte('day', _iso(from))
        .lte('day', _iso(to));
    return [for (final r in rows) _mark(r)];
  }

  @override
  Future<void> setMark(
    Profile owner,
    String staffId,
    DateTime day,
    String? status, {
    String? note,
  }) => _call(() async {
    if (status == null) {
      await _db
          .from('staff_day_marks')
          .delete()
          .eq('staff_id', staffId)
          .eq('day', _iso(day));
      return;
    }
    await _db.from('staff_day_marks').upsert({
      'staff_id': staffId,
      'day': _iso(day),
      'owner_id': owner.id,
      'status': status,
      'note': (note ?? '').trim().isEmpty ? null : note!.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  });

  @override
  Future<List<LeaveRequest>> leaves(Profile owner) async {
    final rows = await _db
        .from('staff_leaves')
        .select('*, store_staff(name)')
        .eq('owner_id', owner.id)
        .order('created_at', ascending: false)
        .limit(200);
    return [for (final r in rows) LeaveRequest.fromRow(r)];
  }

  @override
  Future<void> decideLeave(LeaveRequest l, bool ok, {String? note}) => _call(
    () => _db.rpc(
      'decide_leave',
      params: {'p_id': l.id, 'p_ok': ok, 'p_note': note},
    ),
  );

  static StaffNotice _notice(Map<String, dynamic> r) => StaffNotice(
    id: r['id'] as String,
    body: r['body'] as String,
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    branchId: r['branch_id'] as String?,
  );

  @override
  Future<List<StaffNotice>> notices(Profile owner) async {
    final rows = await _db
        .from('staff_notices')
        .select()
        .eq('owner_id', owner.id)
        .order('created_at', ascending: false)
        .limit(100);
    return [for (final r in rows) _notice(r)];
  }

  @override
  Future<void> addNotice(Profile owner, String body, {String? branchId}) =>
      _call(
        () => _db.from('staff_notices').insert({
          'owner_id': owner.id,
          'body': body.trim(),
          'branch_id': branchId,
        }),
      );

  @override
  Future<void> deleteNotice(StaffNotice n) =>
      _call(() => _db.from('staff_notices').delete().eq('id', n.id));

  @override
  Future<String?> selfieUrl(String path) async {
    try {
      return await _db.storage.from('staff-selfies').createSignedUrl(path, 600);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<StaffJob>> myJobs(Profile me) async {
    final rows = await _db.rpc('my_staff_jobs') as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        StaffJob(
          staffId: r['staff_id'] as String,
          ownerId: r['owner_id'] as String,
          storeName: (r['store_name'] as String?) ?? '',
          staffName: (r['staff_name'] as String?) ?? '',
          branchId: r['branch_id'] as String?,
          branchName: r['branch_name'] as String?,
          lat: (r['lat'] as num?)?.toDouble(),
          lon: (r['lon'] as num?)?.toDouble(),
          radiusM: (r['radius_m'] as num?)?.toInt() ?? 100,
          shiftStart: minutesOf(r['shift_start'] as String),
          shiftEnd: minutesOf(r['shift_end'] as String),
          lateAfterMin: (r['late_after_min'] as num).toInt(),
          halfDayHours: (r['half_day_hours'] as num).toDouble(),
          weeklyOff: (r['weekly_off'] as num?)?.toInt(),
        ),
    ];
  }

  @override
  Future<PunchResult> punch(
    Profile me,
    StaffJob job,
    String kind, {
    required double lat,
    required double lon,
    double? accuracy,
    required Uint8List selfie,
  }) => _call(() async {
    final path =
        '${job.staffId}/${DateTime.now().millisecondsSinceEpoch}-$kind.jpg';
    await _db.storage
        .from('staff-selfies')
        .uploadBinary(
          path,
          selfie,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    final r = await _db.rpc(
      'punch',
      params: {
        'p_staff': job.staffId,
        'p_kind': kind,
        'p_lat': lat,
        'p_lon': lon,
        'p_accuracy': accuracy,
        'p_selfie': path,
      },
    );
    final m = Map<String, dynamic>.from(r as Map);
    return PunchResult(
      late: m['late'] == true,
      distance: (m['distance'] as num?)?.toInt() ?? 0,
    );
  });

  @override
  Future<List<Punch>> myPunches(
    StaffJob job,
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db
        .from('staff_punches')
        .select()
        .eq('staff_id', job.staffId)
        .gte('day', _iso(from))
        .lte('day', _iso(to))
        .order('at');
    return [for (final r in rows) Punch.fromRow(r)];
  }

  @override
  Future<List<DayMark>> myMarks(
    StaffJob job,
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db
        .from('staff_day_marks')
        .select()
        .eq('staff_id', job.staffId)
        .gte('day', _iso(from))
        .lte('day', _iso(to));
    return [for (final r in rows) _mark(r)];
  }

  @override
  Future<List<LeaveRequest>> myLeaves(StaffJob job) async {
    final rows = await _db
        .from('staff_leaves')
        .select()
        .eq('staff_id', job.staffId)
        .order('created_at', ascending: false)
        .limit(50);
    return [for (final r in rows) LeaveRequest.fromRow(r)];
  }

  @override
  Future<void> requestLeave(
    StaffJob job,
    DateTime from,
    DateTime to,
    String kind,
    String reason,
  ) => _call(
    () => _db.rpc(
      'request_leave',
      params: {
        'p_staff': job.staffId,
        'p_from': _iso(from),
        'p_to': _iso(to),
        'p_kind': kind,
        'p_reason': reason,
      },
    ),
  );

  @override
  Future<List<StaffNotice>> myNotices(StaffJob job) async {
    final rows = await _db
        .from('staff_notices')
        .select()
        .eq('owner_id', job.ownerId)
        .order('created_at', ascending: false)
        .limit(50);
    return [for (final r in rows) _notice(r)];
  }
}
