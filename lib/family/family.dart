import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../state/user_role.dart';

/// A family member or supervisor the owner lets manage the account.
class Helper {
  const Helper({required this.id, required this.name, required this.phone});
  final String id;
  final String name;

  /// 10 digits.
  final String phone;
}

/// An account that the signed-in user is allowed to manage.
class HelpedAccount {
  const HelpedAccount({
    required this.ownerId,
    required this.name,
    required this.role,
  });
  final String ownerId;
  final String name;
  final UserRole role;
}

/// Thrown when the server does not let this phone act for the owner.
class NotHelperException implements Exception {
  const NotHelperException();
}

/// Most people an owner can add.
const maxHelpers = 3;

/// Last 10 digits of an Indian mobile number, or null.
String? phoneDigits10(String raw) {
  final d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.length < 10) return null;
  final ten = d.substring(d.length - 10);
  return RegExp(r'^[6-9]\d{9}$').hasMatch(ten) ? ten : null;
}

abstract class FamilyRepository {
  /// Helpers the owner added (owner side).
  Future<List<Helper>> helpers(String ownerId);
  Future<void> addHelper(String ownerId, String name, String phone10);
  Future<void> removeHelper(String id);

  /// Accounts that added the signed-in user's phone as a helper.
  Future<List<HelpedAccount>> helpedAccounts(Profile me);

  /// Starts acting for [ownerId] and returns the owner's profile.
  Future<Profile> startActing(String ownerId);

  /// Back to the user's own account.
  Future<void> stopActing();
}

class DemoFamilyRepository implements FamilyRepository {
  final _rows = <String, List<Helper>>{};

  /// Demo owners by helper phone; filled when helpers are added.
  final _owners = <String, List<(String, String, UserRole)>>{};
  final _names = <String, (String, UserRole)>{};
  var _n = 0;

  /// Lets the demo know an owner's name and role.
  void rememberOwner(Profile p) => _names[p.id] = (p.name, p.role);

  @override
  Future<List<Helper>> helpers(String ownerId) async =>
      List.of(_rows[ownerId] ?? const []);

  @override
  Future<void> addHelper(String ownerId, String name, String phone10) async {
    final list = _rows.putIfAbsent(ownerId, () => []);
    if (list.length >= maxHelpers) throw StateError('limit');
    if (list.any((h) => h.phone == phone10)) return;
    list.add(Helper(id: 'h${++_n}', name: name, phone: phone10));
    final (oName, oRole) = _names[ownerId] ?? ('', UserRole.planter);
    _owners.putIfAbsent(phone10, () => []).add((ownerId, oName, oRole));
  }

  @override
  Future<void> removeHelper(String id) async {
    for (final e in _rows.entries) {
      final h = e.value.where((x) => x.id == id).firstOrNull;
      if (h == null) continue;
      e.value.remove(h);
      _owners[h.phone]?.removeWhere((o) => o.$1 == e.key);
    }
  }

  @override
  Future<List<HelpedAccount>> helpedAccounts(Profile me) async => [
    for (final (id, name, role)
        in _owners[phoneDigits10(me.phone)] ??
            const <(String, String, UserRole)>[])
      HelpedAccount(ownerId: id, name: name, role: role),
  ];

  @override
  Future<Profile> startActing(String ownerId) async {
    final o = _names[ownerId];
    if (o == null) throw const NotHelperException();
    return Profile(id: ownerId, name: o.$1, phone: '', role: o.$2, lang: 'ml');
  }

  @override
  Future<void> stopActing() async {}
}

/// Rows in `account_helpers` (migration 0040). While acting, every API call
/// carries the header `x-act-as`; the database checks it and then treats
/// the call as the owner's.
class SupabaseFamilyRepository implements FamilyRepository {
  SupabaseFamilyRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<Helper>> helpers(String ownerId) async {
    final rows = await _db
        .from('account_helpers')
        .select('id, helper_name, helper_phone')
        .eq('owner_id', ownerId)
        .order('created_at');
    return [
      for (final r in rows)
        Helper(
          id: r['id'] as String,
          name: r['helper_name'] as String? ?? '',
          phone: r['helper_phone'] as String? ?? '',
        ),
    ];
  }

  @override
  Future<void> addHelper(String ownerId, String name, String phone10) =>
      _db.from('account_helpers').insert({
        'owner_id': ownerId,
        'helper_name': name,
        'helper_phone': phone10,
      });

  @override
  Future<void> removeHelper(String id) =>
      _db.from('account_helpers').delete().eq('id', id);

  @override
  Future<List<HelpedAccount>> helpedAccounts(Profile me) async {
    final rows = await _db.rpc('my_helped_accounts') as List<dynamic>;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        HelpedAccount(
          ownerId: r['owner_id'] as String,
          name: r['full_name'] as String? ?? '',
          role: UserRoleX.fromDb(r['role'] as String?) ?? UserRole.planter,
        ),
    ];
  }

  void _setHeader(String? ownerId) {
    final h = Map<String, String>.of(_db.headers);
    if (ownerId == null) {
      h.remove('x-act-as');
    } else {
      h['x-act-as'] = ownerId;
    }
    _db.headers = h;
  }

  @override
  Future<Profile> startActing(String ownerId) async {
    _setHeader(ownerId);
    try {
      // The server answers with the id it now uses for this phone.
      final who = await _db.rpc('acting_whoami') as String?;
      if (who != ownerId) throw const NotHelperException();
      final row = await _db
          .from('profiles')
          .select()
          .eq('id', ownerId)
          .single();
      return Profile(
        id: ownerId,
        name: row['full_name'] as String,
        phone: row['phone'] as String,
        role: UserRoleX.fromDb(row['role'] as String?) ?? UserRole.planter,
        lang: row['language'] as String? ?? 'ml',
      );
    } on PostgrestException catch (_) {
      _setHeader(null);
      throw const NotHelperException();
    } catch (_) {
      _setHeader(null);
      rethrow;
    }
  }

  @override
  Future<void> stopActing() async => _setHeader(null);
}
