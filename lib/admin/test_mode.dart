import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/user_role.dart';

/// Plan of a test account, set by the admin (migration 0052).
enum TestPlan { trial, paid, expired, none }

/// A test account the admin can open (profiles.is_test).
class TestAccount {
  const TestAccount({
    required this.id,
    required this.name,
    required this.role,
    this.plan = TestPlan.none,
    this.hasPlan = true,
  });
  final String id;
  final String name;
  final UserRole role;
  final TestPlan plan;

  /// False for roles without a paid plan (employee, advisor, officer).
  final bool hasPlan;

  static TestPlan planOf(
    DateTime? trialEnds,
    DateTime? paidUntil,
    DateTime now,
  ) {
    if (paidUntil != null && paidUntil.isAfter(now)) return TestPlan.paid;
    if (trialEnds == null) return TestPlan.none;
    return trialEnds.isAfter(now) ? TestPlan.trial : TestPlan.expired;
  }

  TestAccount withPlan(TestPlan p) =>
      TestAccount(id: id, name: name, role: role, plan: p, hasPlan: hasPlan);
}

/// One line of the per-role checklist.
class TestCheck {
  const TestCheck({this.ok, this.note = ''});

  /// True works, false broken, null not tried yet.
  final bool? ok;
  final String note;
}

/// What each role should be able to do, to tick off while testing.
/// Labels: `tm.item.<key>`.
const testItems = <UserRole, List<String>>{
  UserRole.planter: [
    'price',
    'doctorAi',
    'history',
    'aiCompare',
    'myAdvisor',
    'sellLot',
    'inputs',
    'labour',
    'sheet',
    'dryer',
    'planLimits',
  ],
  UserRole.storeOwner: [
    'storeSetup',
    'products',
    'bookings',
    'staff',
    'attendance',
    'planterView',
    'planLimits',
  ],
  UserRole.buyer: [
    'gst',
    'lots',
    'quote',
    'b2bLot',
    'invoice',
    'planterView',
    'planLimits',
  ],
  UserRole.b2b: ['gst', 'b2bLots', 'quote', 'planLimits'],
  UserRole.dryer: [
    'dryerSetup',
    'receive',
    'batches',
    'receipt',
    'reports',
    'planterView',
    'planLimits',
  ],
  UserRole.worker: ['joinFarm', 'workerHome', 'staffPunch', 'leave'],
  UserRole.advisor: ['cases', 'sharedHistory', 'suggestions'],
  UserRole.officer: ['officerCases', 'notices'],
};

abstract class TestModeRepository {
  Future<List<TestAccount>> accounts();

  /// Makes the missing test accounts (one per role). Returns the roles made.
  Future<List<String>> create();

  Future<void> setPlan(String accountId, TestPlan plan);

  /// Notes that the admin opened [accountId].
  Future<void> logOpen(String accountId);

  Future<Map<String, TestCheck>> checks(UserRole role);
  Future<void> saveCheck(UserRole role, String item, TestCheck check);
}

class DemoTestModeRepository implements TestModeRepository {
  DemoTestModeRepository({DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final DateTime Function() clock;
  final List<TestAccount> _accounts = [];
  final Map<String, TestCheck> _checks = {};
  final List<String> opened = [];

  static const _noPlan = {UserRole.worker, UserRole.advisor, UserRole.officer};

  @override
  Future<List<TestAccount>> accounts() async => List.of(_accounts);

  @override
  Future<List<String>> create() async {
    final have = {for (final a in _accounts) a.role};
    final made = <String>[];
    for (final r in testItems.keys) {
      if (have.contains(r)) continue;
      _accounts.add(
        TestAccount(
          id: 'test-${r.dbValue}',
          name: 'Test ${r.dbValue}',
          role: r,
          hasPlan: !_noPlan.contains(r),
          plan: _noPlan.contains(r) ? TestPlan.none : TestPlan.trial,
        ),
      );
      made.add(r.dbValue);
    }
    return made;
  }

  @override
  Future<void> setPlan(String accountId, TestPlan plan) async {
    final i = _accounts.indexWhere((a) => a.id == accountId);
    if (i >= 0) _accounts[i] = _accounts[i].withPlan(plan);
  }

  @override
  Future<void> logOpen(String accountId) async => opened.add(accountId);

  @override
  Future<Map<String, TestCheck>> checks(UserRole role) async => {
    for (final e in _checks.entries)
      if (e.key.startsWith('${role.dbValue}/'))
        e.key.substring(role.dbValue.length + 1): e.value,
  };

  @override
  Future<void> saveCheck(UserRole role, String item, TestCheck check) async =>
      _checks['${role.dbValue}/$item'] = check;
}

class SupabaseTestModeRepository implements TestModeRepository {
  SupabaseTestModeRepository(this._db, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final SupabaseClient _db;
  final DateTime Function() clock;

  @override
  Future<List<TestAccount>> accounts() async {
    final rows = await _db.rpc('admin_test_accounts') as List<dynamic>;
    final now = clock();
    DateTime? at(Object? v) =>
        v == null ? null : DateTime.parse(v as String).toLocal();
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        if (UserRoleX.fromDb(r['role'] as String?) case final role?)
          TestAccount(
            id: r['id'] as String,
            name: r['name'] as String? ?? '',
            role: role,
            hasPlan: r['has_plan'] == true,
            plan: TestAccount.planOf(
              at(r['trial_ends_at']),
              at(r['paid_until']),
              now,
            ),
          ),
    ];
  }

  @override
  Future<List<String>> create() async {
    final r = await _db.functions.invoke('test-accounts', body: const {});
    final data = r.data is Map ? r.data as Map : const {};
    return [for (final m in data['made'] as List? ?? const []) '$m'];
  }

  @override
  Future<void> setPlan(String accountId, TestPlan plan) => _db.rpc(
    'admin_set_test_plan',
    params: {'p_user': accountId, 'p_state': plan.name},
  );

  @override
  Future<void> logOpen(String accountId) => _db.rpc(
    'admin_test_log',
    params: {'p_user': accountId, 'p_action': 'open'},
  );

  @override
  Future<Map<String, TestCheck>> checks(UserRole role) async {
    final rows = await _db
        .from('test_checks')
        .select('item, ok, note')
        .eq('role', role.dbValue);
    return {
      for (final r in rows)
        r['item'] as String: TestCheck(
          ok: r['ok'] as bool?,
          note: r['note'] as String? ?? '',
        ),
    };
  }

  @override
  Future<void> saveCheck(UserRole role, String item, TestCheck check) =>
      _db.from('test_checks').upsert({
        'role': role.dbValue,
        'item': item,
        'ok': check.ok,
        'note': check.note.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'updated_by': _db.auth.currentUser?.id,
      });
}
