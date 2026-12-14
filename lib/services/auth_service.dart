import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/user_role.dart';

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
  /// Sends an OTP to an Indian mobile number (10 digits, no +91).
  Future<void> sendOtp(String phone10);

  /// Returns true when the OTP is correct and the user is signed in.
  Future<bool> verifyOtp(String phone10, String otp);

  /// Loads the signed-in user's profile, or null if they haven't picked a role yet.
  Future<Profile?> loadProfile();

  Future<Profile> saveProfile({
    required String name,
    required UserRole role,
    required String lang,
  });

  Future<void> signOut();

  static String toE164(String phone10) => '+91$phone10';

  static bool isValidPhone(String s) => RegExp(r'^[6-9]\d{9}$').hasMatch(s);
}

/// Real backend: Supabase Auth (SMS OTP) + `profiles` table.
class SupabaseAuthService implements AuthService {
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
    } on AuthException {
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
    await _client.from('profiles').upsert({
      'id': user.id,
      'full_name': name,
      'phone': phone,
      'role': role.dbValue,
      'language': lang,
    });
    return Profile(
      id: user.id,
      name: name,
      phone: phone,
      role: role,
      lang: lang,
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

/// Offline demo used when no Supabase keys are given. OTP is always 123456.
class DemoAuthService implements AuthService {
  String? _phone;
  bool _signedIn = false;
  Profile? _profile;

  static const demoOtp = '123456';

  @override
  Future<void> sendOtp(String phone10) async => _phone = phone10;

  @override
  Future<bool> verifyOtp(String phone10, String otp) async {
    _signedIn = phone10 == _phone && otp == demoOtp;
    return _signedIn;
  }

  @override
  Future<Profile?> loadProfile() async => _signedIn ? _profile : null;

  @override
  Future<Profile> saveProfile({
    required String name,
    required UserRole role,
    required String lang,
  }) async {
    _profile = Profile(
      id: 'demo',
      name: name,
      phone: AuthService.toE164(_phone ?? ''),
      role: role,
      lang: lang,
    );
    return _profile!;
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _profile = null;
  }
}
