import 'package:supabase_flutter/supabase_flutter.dart';

import '../admin/admin.dart';
import '../state/user_role.dart';

/// The admin has blocked this phone number.
class AccountBlockedException implements Exception {
  const AccountBlockedException();
}

/// Profile data the app needs after login.
class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.lang,
  });
  final String id;
  final String name;
  final String phone;
  final UserRole role;
  final String lang;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'role': role.name,
    'lang': lang,
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    id: j['id'] as String,
    name: j['name'] as String,
    phone: j['phone'] as String,
    role: UserRole.values.byName(j['role'] as String),
    lang: j['lang'] as String,
  );
}

/// Phone OTP login and profile storage.
abstract class AuthService {
  /// True when a login from an earlier app start is still saved on the
  /// phone, so the app can open without asking for an OTP again.
  bool get hasSession;

  /// Sends an OTP to an Indian mobile number (10 digits, no +91).
  Future<void> sendOtp(String phone10);

  /// Returns true when the OTP is correct and the user is signed in.
  Future<bool> verifyOtp(String phone10, String otp);

  /// Loads the signed-in user's profile, or null if they haven't picked a role yet.
  /// Throws [AccountBlockedException] when the admin blocked the account.
  Future<Profile?> loadProfile();

  /// Advisor or admin role an admin gave this phone before first login.
  Future<UserRole?> invitedRole();

  Future<Profile> saveProfile({
    required String name,
    required UserRole role,
    required String lang,
  });

  /// Saves the app language chosen in My account (used for push texts too).
  Future<void> saveLanguage(String lang);

  Future<void> signOut();

  /// Deletes the account and all personal data, then signs out.
  /// Throws [AccountDeleteException] when it cannot be done.
  Future<void> deleteAccount();

  static String toE164(String phone10) => '+91$phone10';

  static bool isValidPhone(String s) => RegExp(r'^[6-9]\d{9}$').hasMatch(s);
}

/// Real backend: Supabase Auth (SMS OTP) + `profiles` table.
class SupabaseAuthService implements AuthService {
  @override
  bool get hasSession => _client.auth.currentSession != null;

  SupabaseAuthService(this._client);
  final SupabaseClient _client;

  @override
  Future<void> sendOtp(String phone10) =>
      _client.auth.signInWithOtp(phone: AuthService.toE164(phone10));

  @override
  Future<bool> verifyOtp(String phone10, String otp) async {
    try {
      final res = await _client.auth.verifyOTP(
        type: OtpType.sms,
        phone: AuthService.toE164(phone10),
        token: otp,
      );
      return res.session != null;
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('banned')) {
        throw const AccountBlockedException();
      }
      return false;
    }
  }

  @override
  Future<Profile?> loadProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) return null;
    if (row['blocked'] == true) {
      await _client.auth.signOut();
      throw const AccountBlockedException();
    }
    final role = UserRoleX.fromDb(row['role'] as String?);
    if (role == null) return null;
    return Profile(
      id: user.id,
      name: row['full_name'] as String,
      phone: row['phone'] as String,
      role: role,
      lang: row['language'] as String,
    );
  }

  @override
  Future<Profile> saveProfile({
    required String name,
    required UserRole role,
    required String lang,
  }) async {
    final user = _client.auth.currentUser!;
    final phone = user.phone ?? '';
    // The database replaces the role with the admin's invite, if any.
    final row = await _client
        .from('profiles')
        .upsert({
          'id': user.id,
          'full_name': name,
          'phone': phone,
          'role': role.dbValue,
          'language': lang,
        })
        .select()
        .single();
    return Profile(
      id: user.id,
      name: row['full_name'] as String? ?? name,
      phone: phone,
      role: UserRoleX.fromDb(row['role'] as String?) ?? role,
      lang: lang,
    );
  }

  @override
  Future<UserRole?> invitedRole() async =>
      UserRoleX.fromDb(await _client.rpc('my_invite') as String?);

  @override
  Future<void> saveLanguage(String lang) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('profiles').update({'language': lang}).eq('id', user.id);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  /// The `delete-account` Edge Function removes photos and the auth user;
  /// the database deletes the rest (migration 0016).
  @override
  Future<void> deleteAccount() async {
    try {
      final r = await _client.functions.invoke('delete-account');
      if (r.status != 200) throw AccountDeleteException('${r.data}');
    } on FunctionException catch (e) {
      throw AccountDeleteException('${e.details}');
    }
    await _client.auth.signOut();
  }
}

/// Offline demo used when no Supabase keys are given. OTP is always 123456.
class DemoAuthService implements AuthService {
  DemoAuthService({DemoStaffDirectory? staff})
    : staff = staff ?? DemoStaffDirectory();

  /// Demo advisor 9000000001 and demo admin 9000000002, plus anyone the
  /// demo admin adds.
  final DemoStaffDirectory staff;
  String? _phone;
  bool _signedIn = false;
  Profile? _profile;

  static const demoOtp = '123456';

  /// Demo logins are kept in memory only.
  @override
  bool get hasSession => false;

  @override
  Future<void> sendOtp(String phone10) async => _phone = phone10;

  @override
  Future<bool> verifyOtp(String phone10, String otp) async {
    final ok = phone10 == _phone && otp == demoOtp;
    if (ok && staff.isBlocked(phone10)) throw const AccountBlockedException();
    _signedIn = ok;
    return _signedIn;
  }

  @override
  Future<Profile?> loadProfile() async => _signedIn ? _profile : null;

  @override
  Future<UserRole?> invitedRole() async =>
      _phone == null ? null : staff.roleFor(_phone!);

  @override
  Future<Profile> saveProfile({
    required String name,
    required UserRole role,
    required String lang,
  }) async {
    final invited = _phone == null ? null : staff.roleFor(_phone!);
    if (invited == null && !role.selfSignup) {
      throw StateError('Advisor and admin roles are given by an admin');
    }
    _profile = Profile(
      id: 'demo-${_phone ?? ''}',
      name: name,
      phone: AuthService.toE164(_phone ?? ''),
      role: invited ?? role,
      lang: lang,
    );
    return _profile!;
  }

  @override
  Future<void> saveLanguage(String lang) async {
    final p = _profile;
    if (p == null) return;
    _profile = Profile(
      id: p.id,
      name: p.name,
      phone: p.phone,
      role: p.role,
      lang: lang,
    );
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _profile = null;
  }

  /// Phones whose demo account was deleted in this session.
  final deletedPhones = <String>{};

  @override
  Future<void> deleteAccount() async {
    if (_phone != null) deletedPhones.add(_phone!);
    await signOut();
  }
}

/// Account deletion failed (e.g. last admin, or no connection).
class AccountDeleteException implements Exception {
  AccountDeleteException(this.reason);
  final String reason;
  @override
  String toString() => 'AccountDeleteException: $reason';
}
