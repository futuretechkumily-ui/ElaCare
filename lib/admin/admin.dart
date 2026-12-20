import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/user_role.dart';

/// Last 10 digits of a phone number ("+91 98470 12345" -> "9847012345").
String phone10(String phone) {
  final d = phone.replaceAll(RegExp(r'\D'), '');
  return d.length <= 10 ? d : d.substring(d.length - 10);
}

/// A person the admin has added as advisor or admin who has not logged in yet.
class StaffInvite {
  const StaffInvite({required this.phone, required this.role, this.name});
  final String phone;
  final UserRole role;
  final String? name;
}

/// One signed-up user, as the admin sees them.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.place,
    this.blocked = false,
    this.createdAt,
  });
  final String id;
  final String name;
  final String phone;
  final UserRole role;
  final String? place;
  final bool blocked;
  final DateTime? createdAt;

  AdminUser copyWith({bool? blocked, UserRole? role, String? name}) =>
      AdminUser(
        id: id,
        name: name ?? this.name,
        phone: phone,
        role: role ?? this.role,
        place: place,
        blocked: blocked ?? this.blocked,
        createdAt: createdAt,
      );

  factory AdminUser.fromRow(Map<String, dynamic> r) => AdminUser(
    id: r['id'] as String,
    name: (r['full_name'] as String?) ?? '',
    phone: (r['phone'] as String?) ?? '',
    role: UserRoleX.fromDb(r['role'] as String?) ?? UserRole.planter,
    place: r['panchayat'] as String?,
    blocked: (r['blocked'] as bool?) ?? false,
    createdAt: r['created_at'] == null
        ? null
        : DateTime.parse(r['created_at'] as String).toLocal(),
  );
}

/// A store waiting for the admin's approval before planters can see it.
class PendingStore {
  const PendingStore({
    required this.id,
    required this.name,
    required this.place,
    required this.ownerName,
    required this.ownerPhone,
  });
  final String id;
  final String name;
  final String place;
  final String ownerName;
  final String ownerPhone;
}

/// Numbers for the top of the admin panel.
class AdminStats {
  const AdminStats({
    required this.byRole,
    required this.blocked,
    required this.openCases,
    required this.pendingStores,
    required this.invites,
    required this.openLots,
    this.extra = const {},
  });
  final Map<UserRole, int> byRole;

  /// Activity numbers from admin_stats() (keys in [adminExtraStats]).
  final Map<String, num> extra;
  final int blocked;
  final int openCases;
  final int pendingStores;
  final int invites;
  final int openLots;

  int get users => byRole.values.fold(0, (a, b) => a + b);

  factory AdminStats.fromJson(Map<String, dynamic> j) => AdminStats(
    byRole: {
      for (final e in (j['roles'] as Map? ?? const {}).entries)
        ?UserRoleX.fromDb(e.key as String): (e.value as num).toInt(),
    },
    blocked: (j['blocked'] as num? ?? 0).toInt(),
    openCases: (j['open_cases'] as num? ?? 0).toInt(),
    pendingStores: (j['pending_stores'] as num? ?? 0).toInt(),
    invites: (j['invites'] as num? ?? 0).toInt(),
    openLots: (j['open_lots'] as num? ?? 0).toInt(),
    extra: {
      for (final k in adminExtraStats)
        if (j[k] is num) k: j[k] as num,
    },
  );
}

/// Activity numbers the admin home shows, in order.
const adminExtraStats = [
  'new_today',
  'new_7d',
  'new_30d',
  'paid',
  'trial',
  'lots_7d',
  'deals_30d',
  'deal_kg_30d',
  'deal_value_30d',
  'gst_pending',
  'support_open',
  'reports_open',
  'dryers_pending',
  'scans_today',
  'posts_7d',
];

/// What happened when the admin added a staff member.
enum StaffAdded {
  /// The phone already had an account; its role changed now.
  updated,

  /// No account yet; the role applies when they first log in.
  invited,
}

class AdminException implements Exception {
  const AdminException(this.code);

  /// 'self' (cannot block yourself), 'role' (not a staff role), 'phone'.
  final String code;
  @override
  String toString() => 'AdminException($code)';
}

/// Control panel actions. Only an admin may call these; the database
/// enforces that too (migration 0013).
abstract class AdminRepository {
  Future<AdminStats> stats();
  Future<List<AdminUser>> users();
  Future<void> setBlocked(AdminUser user, bool blocked, {required String me});
  Future<List<StaffInvite>> invites();

  /// Makes [phone] an advisor or admin (now, or at first login).
  Future<StaffAdded> addStaff(String phone, String name, UserRole role);
  Future<void> removeInvite(String phone);
  Future<List<PendingStore>> pendingStores();
  Future<void> approveStore(String storeId);

  /// Sends [message] to every active user with one of [to]
  /// (empty = everyone). Returns how many got it.
  Future<int> announce(String message, Set<UserRole> to);
}

void _checkStaff(String phone, UserRole role) {
  if (!role.isStaff) throw const AdminException('role');
  if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone10(phone))) {
    throw const AdminException('phone');
  }
}

/// Who is staff or blocked in demo mode. Shared by the demo login and
/// the demo admin panel so that adding an advisor really lets that phone
/// log in as advisor.
class DemoStaffDirectory {
  DemoStaffDirectory({Map<String, StaffInvite>? invites})
    : invites =
          invites ??
          {
            '9000000001': const StaffInvite(
              phone: '9000000001',
              role: UserRole.advisor,
              name: 'Dr. Anitha (demo advisor)',
            ),
            '9000000002': const StaffInvite(
              phone: '9000000002',
              role: UserRole.admin,
              name: 'Admin (demo)',
            ),
          };

  /// phone10 -> role, for invites not used yet. Demo invites stay usable
  /// after login so the demo can be shown again.
  final Map<String, StaffInvite> invites;

  /// Accounts with a role set by the admin, by phone10.
  final Map<String, UserRole> roles = {};
  final Set<String> blockedPhones = {};

  UserRole? roleFor(String phone) =>
      roles[phone10(phone)] ?? invites[phone10(phone)]?.role;
  bool isBlocked(String phone) => blockedPhones.contains(phone10(phone));
}

class DemoAdminRepository implements AdminRepository {
  DemoAdminRepository({
    DemoStaffDirectory? directory,
    this.openCases,
    this.onAnnounce,
  }) : directory = directory ?? DemoStaffDirectory();

  final DemoStaffDirectory directory;

  /// How many advisory cases are open (from the advisory repository).
  final Future<int> Function()? openCases;

  /// Delivers an announcement to the demo notification list.
  final void Function(String message, Set<UserRole> to)? onAnnounce;

  final List<AdminUser> _users = [
    AdminUser(
      id: 'u1',
      name: 'Joseph Mathew',
      phone: '+919847012345',
      role: UserRole.planter,
      place: 'Vandanmedu',
      createdAt: DateTime(2026, 12, 1),
    ),
    AdminUser(
      id: 'u2',
      name: 'Saly Thomas',
      phone: '+919847055501',
      role: UserRole.planter,
      place: 'Kumily',
      createdAt: DateTime(2026, 12, 3),
    ),
    AdminUser(
      id: 'u3',
      name: 'Kumily Agro Centre',
      phone: '+919447020202',
      role: UserRole.storeOwner,
      place: 'Kumily',
      createdAt: DateTime(2026, 12, 4),
    ),
    AdminUser(
      id: 'u4',
      name: 'Spice Traders',
      phone: '+919495030303',
      role: UserRole.buyer,
      place: 'Puttady',
      createdAt: DateTime(2026, 12, 5),
    ),
    AdminUser(
      id: 'u5',
      name: 'Raju Kumar',
      phone: '+917012040404',
      role: UserRole.worker,
      place: 'Vandanmedu',
      createdAt: DateTime(2026, 12, 6),
    ),
    AdminUser(
      id: 'u6',
      name: 'Dr. Anitha',
      phone: '+919000000001',
      role: UserRole.advisor,
      place: 'Myladumpara',
      createdAt: DateTime(2026, 12, 7),
    ),
  ];

  final List<PendingStore> _pending = [
    const PendingStore(
      id: 's-new-1',
      name: 'Nedumkandam Agri Stores',
      place: 'Nedumkandam',
      ownerName: 'Biju P.',
      ownerPhone: '+919447061616',
    ),
    const PendingStore(
      id: 's-new-2',
      name: 'Green Valley Fertilisers',
      place: 'Kattappana',
      ownerName: 'Shaji K.',
      ownerPhone: '+919847072727',
    ),
  ];

  @override
  Future<AdminStats> stats() async {
    final byRole = <UserRole, int>{};
    for (final u in _users.where((u) => !u.blocked)) {
      byRole[u.role] = (byRole[u.role] ?? 0) + 1;
    }
    return AdminStats(
      byRole: byRole,
      blocked: _users.where((u) => u.blocked).length,
      openCases: await openCases?.call() ?? 0,
      pendingStores: _pending.length,
      invites: (await invites()).length,
      openLots: 3,
      extra: const {
        'new_today': 2,
        'new_7d': 9,
        'new_30d': 31,
        'paid': 12,
        'trial': 19,
        'lots_7d': 6,
        'deals_30d': 4,
        'deal_kg_30d': 820,
        'deal_value_30d': 1984000,
        'gst_pending': 1,
        'support_open': 1,
        'reports_open': 0,
        'dryers_pending': 1,
        'scans_today': 5,
        'posts_7d': 2,
      },
    );
  }

  @override
  Future<List<AdminUser>> users() async => List.of(_users);

  @override
  Future<void> setBlocked(
    AdminUser user,
    bool blocked, {
    required String me,
  }) async {
    if (user.id == me) throw const AdminException('self');
    final i = _users.indexWhere((u) => u.id == user.id);
    if (i >= 0) _users[i] = _users[i].copyWith(blocked: blocked);
    if (blocked) {
      directory.blockedPhones.add(phone10(user.phone));
    } else {
      directory.blockedPhones.remove(phone10(user.phone));
    }
  }

  @override
  Future<List<StaffInvite>> invites() async => [
    for (final inv in directory.invites.values)
      if (!_users.any((u) => phone10(u.phone) == inv.phone)) inv,
  ];

  @override
  Future<StaffAdded> addStaff(String phone, String name, UserRole role) async {
    _checkStaff(phone, role);
    final p = phone10(phone);
    final i = _users.indexWhere((u) => phone10(u.phone) == p);
    if (i >= 0) {
      _users[i] = _users[i].copyWith(
        role: role,
        name: name.trim().isEmpty ? null : name.trim(),
      );
      directory.roles[p] = role;
      return StaffAdded.updated;
    }
    directory.invites[p] = StaffInvite(
      phone: p,
      role: role,
      name: name.trim().isEmpty ? null : name.trim(),
    );
    return StaffAdded.invited;
  }

  @override
  Future<void> removeInvite(String phone) async =>
      directory.invites.remove(phone10(phone));

  @override
  Future<List<PendingStore>> pendingStores() async => List.of(_pending);

  @override
  Future<void> approveStore(String storeId) async =>
      _pending.removeWhere((s) => s.id == storeId);

  @override
  Future<int> announce(String message, Set<UserRole> to) async {
    onAnnounce?.call(message, to);
    return _users
        .where((u) => !u.blocked && (to.isEmpty || to.contains(u.role)))
        .length;
  }
}

/// Uses the admin-only functions and policies of migration 0013.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<AdminStats> stats() async => AdminStats.fromJson(
    Map<String, dynamic>.from(await _db.rpc('admin_stats') as Map),
  );

  @override
  Future<List<AdminUser>> users() async => [
    for (final r
        in await _db
            .from('profiles')
            .select(
              'id, full_name, phone, role, panchayat, blocked, created_at',
            )
            .order('created_at', ascending: false)
            .limit(1000))
      AdminUser.fromRow(r),
  ];

  @override
  Future<void> setBlocked(
    AdminUser user,
    bool blocked, {
    required String me,
  }) async {
    if (user.id == me) throw const AdminException('self');
    await _db.rpc(
      'admin_set_blocked',
      params: {'p_user': user.id, 'p_blocked': blocked},
    );
  }

  @override
  Future<List<StaffInvite>> invites() async => [
    for (final r
        in await _db
            .from('staff_invites')
            .select()
            .order('created_at', ascending: false))
      StaffInvite(
        phone: r['phone'] as String,
        role: UserRoleX.fromDb(r['role'] as String?) ?? UserRole.advisor,
        name: r['full_name'] as String?,
      ),
  ];

  @override
  Future<StaffAdded> addStaff(String phone, String name, UserRole role) async {
    _checkStaff(phone, role);
    final res = await _db.rpc(
      'admin_add_staff',
      params: {
        'p_phone': phone10(phone),
        'p_name': name.trim(),
        'p_role': role.dbValue,
      },
    );
    return res == 'updated' ? StaffAdded.updated : StaffAdded.invited;
  }

  @override
  Future<void> removeInvite(String phone) =>
      _db.from('staff_invites').delete().eq('phone', phone10(phone));

  @override
  Future<List<PendingStore>> pendingStores() async => [
    for (final r
        in await _db
            .from('stores')
            .select('id, name, place, owner:profiles(full_name, phone)')
            .eq('approved', false)
            .order('created_at'))
      PendingStore(
        id: r['id'] as String,
        name: (r['name'] as String?) ?? '',
        place: (r['place'] as String?) ?? '',
        ownerName: ((r['owner'] as Map?)?['full_name'] as String?) ?? '',
        ownerPhone: ((r['owner'] as Map?)?['phone'] as String?) ?? '',
      ),
  ];

  @override
  Future<void> approveStore(String storeId) =>
      _db.from('stores').update({'approved': true}).eq('id', storeId);

  @override
  Future<int> announce(String message, Set<UserRole> to) async {
    final n = await _db.rpc(
      'admin_announce',
      params: {
        'p_message': message.trim(),
        'p_roles': [for (final r in to) r.dbValue],
      },
    );
    return (n as num?)?.toInt() ?? 0;
  }
}
