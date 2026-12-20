import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../state/user_role.dart';

/// Notification groups a user can turn off (migration 0041
/// `notify_category`). Account, payment, GST and support messages are
/// always sent.
const notifyCategories = [
  'lots',
  'deals',
  'store',
  'labour',
  'dryer',
  'workers',
  'advisor',
  'news',
  'prices',
  'todo',
  'weather',
  'staff',
];

/// Which groups make sense for a role (the settings screen shows only these).
List<String> notifyCategoriesFor(UserRole role) => switch (role) {
  UserRole.planter => [
    'deals',
    'store',
    'labour',
    'dryer',
    'workers',
    'advisor',
    'news',
    'prices',
    'todo',
    'weather',
  ],
  // Dealers, stores and dryers may use the planter screens for free, so
  // they can also get work-plan and weather messages.
  UserRole.buyer => ['lots', 'deals', 'news', 'prices', 'todo', 'weather'],
  UserRole.b2b => ['lots', 'deals', 'news', 'prices'],
  UserRole.storeOwner => [
    'store',
    'staff',
    'news',
    'prices',
    'todo',
    'weather',
  ],
  UserRole.dryer => ['dryer', 'news', 'prices', 'todo', 'weather'],
  UserRole.worker => ['workers', 'labour', 'staff', 'news'],
  _ => ['advisor', 'news'],
};

class NotifySettings {
  const NotifySettings({this.muted = const {}, this.lotAlertKm});
  final Set<String> muted;

  /// Dealer: new lots only within this many km (null = all lots).
  final int? lotAlertKm;

  NotifySettings copyWith({Set<String>? muted, int? Function()? lotAlertKm}) =>
      NotifySettings(
        muted: muted ?? this.muted,
        lotAlertKm: lotAlertKm == null ? this.lotAlertKm : lotAlertKm(),
      );
}

enum GstStatus { none, pending, verified, rejected }

class GstInfo {
  const GstInfo({
    required this.status,
    this.gstin,
    this.legalName,
    this.note,
    this.licenceNo,
    this.userId,
    this.userName,
    this.phone,
    this.role,
    this.submittedAt,
  });
  final GstStatus status;
  final String? gstin;
  final String? legalName;
  final String? note;

  /// Spices Board dealer licence (B2B buyers).
  final String? licenceNo;

  // Admin list only.
  final String? userId;
  final String? userName;
  final String? phone;
  final UserRole? role;
  final DateTime? submittedAt;

  static const none = GstInfo(status: GstStatus.none);

  /// The user may quote (a GST number is given and not rejected).
  bool get canTrade =>
      status == GstStatus.pending || status == GstStatus.verified;

  /// A B2B buyer trades only after the admin verified the number; a
  /// dealer may start while it is being checked.
  bool canTradeAs(UserRole role) =>
      role == UserRole.b2b ? status == GstStatus.verified : canTrade;
}

/// Roles that must give a GST number before trading (Jinu, 2026-12-20):
/// cardamom dealers and B2B buyers.
bool needsGst(UserRole role) => role.isTrader;

const _gstChars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/// Checks a GSTIN's shape, state code and check character, the same way
/// the database does (`gstin_valid`, migration 0041).
bool gstinValid(String input) {
  final g = input.replaceAll(RegExp(r'\s'), '').toUpperCase();
  if (!RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$')
      .hasMatch(g)) {
    return false;
  }
  final state = int.parse(g.substring(0, 2));
  if (!((state >= 1 && state <= 38) || state == 97 || state == 99)) {
    return false;
  }
  var total = 0;
  for (var i = 0; i < 14; i++) {
    final v = _gstChars.indexOf(g[i]);
    final prod = v * (i.isOdd ? 2 : 1);
    total += prod ~/ 36 + prod % 36;
  }
  return _gstChars[(36 - total % 36) % 36] == g[14];
}

class ReferralInfo {
  const ReferralInfo({
    required this.code,
    this.count = 0,
    this.days = 0,
    this.claimed = false,
  });
  final String code;

  /// Friends who joined with this code, and the free days they earned.
  final int count;
  final int days;

  /// This user already entered a friend's code.
  final bool claimed;
}

/// A cardamom dealer in the planter's "dealers near me" list.
class NearbyDealer {
  const NearbyDealer({
    required this.id,
    required this.name,
    this.place,
    this.km,
    this.gstVerified = false,
  });
  final String id;
  final String name;
  final String? place;
  final double? km;
  final bool gstVerified;
}

/// A server rule said no; [code] is a string-table key suffix
/// (gst_invalid, gst_taken, ref_bad, ref_used, ref_late, ref_self,
/// gst_required, own_lot).
class ExtrasException implements Exception {
  const ExtrasException(this.code);
  final String code;
  @override
  String toString() => code;
}

const _knownCodes = [
  'gst_invalid',
  'wrong_market',
  'b2b_dealer_only',
  'gst_taken',
  'gst_required',
  'own_lot',
  'ref_bad',
  'ref_used',
  'ref_late',
  'ref_self',
];

/// Turns a database error into an [ExtrasException] when it is one of ours.
Object mapDbError(Object e) {
  final text = e is PostgrestException ? e.message : '$e';
  for (final c in _knownCodes) {
    if (text.contains(c)) return ExtrasException(c);
  }
  return e;
}

/// Notification settings, GST, refer-a-friend and the dealer finder.
abstract class ExtrasRepository {
  Future<NotifySettings> notifySettings(Profile me);
  Future<void> saveNotifySettings(Profile me, NotifySettings s);

  Future<GstInfo> myGst(Profile me);

  /// Returns the new status. Throws [ExtrasException] gst_invalid / gst_taken.
  /// [licence]: Spices Board dealer licence number (B2B buyers).
  Future<GstStatus> submitGst(
    Profile me,
    String gstin,
    String legalName, {
    String? licence,
  });
  Future<List<GstInfo>> adminGstList({GstStatus? status});
  Future<void> adminDecideGst(String userId, bool ok, String note);

  Future<ReferralInfo> myReferrals(Profile me);

  /// Returns the friend's name. Throws [ExtrasException] ref_*.
  Future<String> claimReferral(Profile me, String code);

  Future<List<NearbyDealer>> nearbyDealers(
    Profile me, {
    double? lat,
    double? lon,
    int? km,
  });
}

class DemoExtrasRepository implements ExtrasRepository {
  final Map<String, NotifySettings> _settings = {};
  final Map<String, GstInfo> _gst = {};
  final Map<String, Profile> _who = {};
  final Map<String, String> _referredBy = {};
  final Map<String, int> _bonus = {};

  /// Demo dealers near Kumily (km from the planter's farm).
  static const demoDealers = [
    NearbyDealer(
      id: 'd1',
      name: 'Spice Traders Kumily',
      place: 'Kumily',
      km: 3.2,
      gstVerified: true,
    ),
    NearbyDealer(
      id: 'd2',
      name: 'Vandanmedu Cardamom Co',
      place: 'Vandanmedu',
      km: 14.5,
      gstVerified: true,
    ),
    NearbyDealer(id: 'd3', name: 'Bodi Spices', place: 'Bodinayakanur', km: 38),
    NearbyDealer(
      id: 'd4',
      name: 'Kattappana Traders',
      place: 'Kattappana',
      km: 27.4,
    ),
  ];

  static String codeFor(String id) {
    final hex = id.replaceAll('-', '').toUpperCase();
    return (hex.length >= 8 ? hex.substring(0, 8) : hex.padRight(8, '0'));
  }

  @override
  Future<NotifySettings> notifySettings(Profile me) async =>
      _settings[me.id] ?? const NotifySettings();

  @override
  Future<void> saveNotifySettings(Profile me, NotifySettings s) async =>
      _settings[me.id] = s;

  @override
  Future<GstInfo> myGst(Profile me) async => _gst[me.id] ?? GstInfo.none;

  @override
  Future<GstStatus> submitGst(
    Profile me,
    String gstin,
    String legalName, {
    String? licence,
  }) async {
    final g = gstin.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (!gstinValid(g)) throw const ExtrasException('gst_invalid');
    for (final e in _gst.entries) {
      if (e.key != me.id &&
          e.value.gstin == g &&
          e.value.status != GstStatus.rejected) {
        throw const ExtrasException('gst_taken');
      }
    }
    final old = _gst[me.id];
    final lic = (licence ?? '').trim().isEmpty ? null : licence!.trim();
    if (old?.status == GstStatus.verified &&
        old?.gstin == g &&
        (lic == null || lic == old?.licenceNo)) {
      return GstStatus.verified;
    }
    _who[me.id] = me;
    _gst[me.id] = GstInfo(
      status: GstStatus.pending,
      gstin: g,
      legalName: legalName.trim().isEmpty ? null : legalName.trim(),
      licenceNo: lic ?? old?.licenceNo,
      submittedAt: DateTime.now(),
    );
    return GstStatus.pending;
  }

  @override
  Future<List<GstInfo>> adminGstList({GstStatus? status}) async => [
    for (final e in _gst.entries)
      if (status == null || e.value.status == status)
        GstInfo(
          status: e.value.status,
          gstin: e.value.gstin,
          legalName: e.value.legalName,
          note: e.value.note,
          licenceNo: e.value.licenceNo,
          userId: e.key,
          userName: _who[e.key]?.name,
          phone: _who[e.key]?.phone,
          role: _who[e.key]?.role,
          submittedAt: e.value.submittedAt,
        ),
  ];

  @override
  Future<void> adminDecideGst(String userId, bool ok, String note) async {
    final g = _gst[userId];
    if (g == null) return;
    _gst[userId] = GstInfo(
      status: ok ? GstStatus.verified : GstStatus.rejected,
      gstin: g.gstin,
      legalName: g.legalName,
      note: note.trim().isEmpty ? null : note.trim(),
      licenceNo: g.licenceNo,
      submittedAt: g.submittedAt,
    );
  }

  @override
  Future<ReferralInfo> myReferrals(Profile me) async {
    final friends = _referredBy.values.where((r) => r == me.id).length;
    return ReferralInfo(
      code: codeFor(me.id),
      count: friends,
      days: _bonus[me.id] ?? 0,
      claimed: _referredBy.containsKey(me.id),
    );
  }

  /// Demo profiles by referral code (filled as users open the refer screen).
  final Map<String, Profile> _byCode = {};

  void rememberForReferral(Profile p) => _byCode[codeFor(p.id)] = p;

  @override
  Future<String> claimReferral(Profile me, String code) async {
    final c = code.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();
    if (c.length != 8) throw const ExtrasException('ref_bad');
    if (_referredBy.containsKey(me.id)) {
      throw const ExtrasException('ref_used');
    }
    final friend = _byCode[c];
    if (friend == null) throw const ExtrasException('ref_bad');
    if (friend.id == me.id) throw const ExtrasException('ref_self');
    _referredBy[me.id] = friend.id;
    _bonus[friend.id] = (_bonus[friend.id] ?? 0) + 30;
    return friend.name;
  }

  @override
  Future<List<NearbyDealer>> nearbyDealers(
    Profile me, {
    double? lat,
    double? lon,
    int? km,
  }) async {
    final list = [
      for (final d in demoDealers)
        if (km == null || d.km == null || d.km! <= km) d,
    ]..sort((a, b) => (a.km ?? 1e9).compareTo(b.km ?? 1e9));
    return list;
  }
}

class SupabaseExtrasRepository implements ExtrasRepository {
  SupabaseExtrasRepository(this._db);
  final SupabaseClient _db;

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      throw mapDbError(e);
    }
  }

  @override
  Future<NotifySettings> notifySettings(Profile me) async {
    final r = await _db
        .from('profiles')
        .select('muted_kinds, lot_alert_km')
        .eq('id', me.id)
        .single();
    return NotifySettings(
      muted: {...((r['muted_kinds'] as List?) ?? const []).cast<String>()},
      lotAlertKm: (r['lot_alert_km'] as num?)?.toInt(),
    );
  }

  @override
  Future<void> saveNotifySettings(Profile me, NotifySettings s) => _db
      .from('profiles')
      .update({'muted_kinds': s.muted.toList(), 'lot_alert_km': s.lotAlertKm})
      .eq('id', me.id);

  static GstStatus _status(String? s) => switch (s) {
    'pending' => GstStatus.pending,
    'verified' => GstStatus.verified,
    'rejected' => GstStatus.rejected,
    _ => GstStatus.none,
  };

  @override
  Future<GstInfo> myGst(Profile me) async {
    final r = await _db
        .from('business_gst')
        .select()
        .eq('user_id', me.id)
        .maybeSingle();
    if (r == null) return GstInfo.none;
    return GstInfo(
      status: _status(r['status'] as String?),
      gstin: r['gstin'] as String?,
      legalName: r['legal_name'] as String?,
      note: r['note'] as String?,
      licenceNo: r['licence_no'] as String?,
    );
  }

  @override
  Future<GstStatus> submitGst(
    Profile me,
    String gstin,
    String legalName, {
    String? licence,
  }) => _call(() async {
    final s = await _db.rpc(
      'submit_gstin',
      params: {
        'p_gstin': gstin,
        'p_name': legalName,
        if ((licence ?? '').trim().isNotEmpty) 'p_licence': licence!.trim(),
      },
    );
    return _status(s as String?);
  });

  @override
  Future<List<GstInfo>> adminGstList({GstStatus? status}) async {
    final rows = await _db.rpc(
      'admin_gst_list',
      params: {'p_status': status?.name},
    );
    return [
      for (final r in rows as List)
        GstInfo(
          status: _status(r['status'] as String?),
          gstin: r['gstin'] as String?,
          legalName: r['legal_name'] as String?,
          note: r['note'] as String?,
          licenceNo: r['licence_no'] as String?,
          userId: r['user_id'] as String?,
          userName: r['name'] as String?,
          phone: r['phone'] as String?,
          role: UserRoleX.fromDb(r['role'] as String?),
          submittedAt: DateTime.tryParse('${r['submitted_at']}')?.toLocal(),
        ),
    ];
  }

  @override
  Future<void> adminDecideGst(String userId, bool ok, String note) => _db.rpc(
    'admin_decide_gst',
    params: {'p_user': userId, 'p_ok': ok, 'p_note': note},
  );

  @override
  Future<ReferralInfo> myReferrals(Profile me) async {
    final r = Map<String, dynamic>.from(await _db.rpc('my_referrals') as Map);
    return ReferralInfo(
      code: r['code'] as String,
      count: (r['count'] as num?)?.toInt() ?? 0,
      days: (r['days'] as num?)?.toInt() ?? 0,
      claimed: r['claimed'] == true,
    );
  }

  @override
  Future<String> claimReferral(Profile me, String code) => _call(
    () async =>
        '${await _db.rpc('claim_referral', params: {'p_code': code}) ?? ''}',
  );

  @override
  Future<List<NearbyDealer>> nearbyDealers(
    Profile me, {
    double? lat,
    double? lon,
    int? km,
  }) async {
    final rows = await _db.rpc(
      'nearby_dealers',
      params: {'p_lat': lat, 'p_lon': lon, 'p_km': km},
    );
    return [
      for (final r in rows as List)
        NearbyDealer(
          id: r['id'] as String,
          name: (r['name'] as String?) ?? '',
          place: r['place'] as String?,
          km: (r['km'] as num?)?.toDouble(),
          gstVerified: r['gst_verified'] == true,
        ),
    ];
  }
}
