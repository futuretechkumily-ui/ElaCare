import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../state/user_role.dart';

/// Yearly price in rupees for each paying role. Workers, advisors and
/// admins never pay. Keep in step with plan_price() in migration 0019.
int? yearlyPrice(UserRole r) => switch (r) {
  UserRole.planter => 399,
  UserRole.storeOwner => 1999,
  UserRole.buyer || UserRole.b2b => 2999,
  UserRole.dryer => 1000,
  _ => null,
};

/// Free trial from the first login, per role (plan_trial_days()).
int? trialDays(UserRole r) => switch (r) {
  UserRole.planter || UserRole.dryer => 60,
  UserRole.storeOwner || UserRole.buyer || UserRole.b2b => 30,
  _ => null,
};

/// UPI ID that receives plan payments (given by Jinu 2026-12-16).
/// Override at build time:
///   --dart-define=UPI_ID=yourname@bank --dart-define=UPI_NAME="FPGCI Pvt Ltd"
const upiId = String.fromEnvironment(
  'UPI_ID',
  defaultValue: 'bhqr.3419482A@sib',
);
const upiName = String.fromEnvironment(
  'UPI_NAME',
  defaultValue: 'FPGCI Pvt Ltd',
);

/// upi://pay link that opens GPay, PhonePe, Paytm or any UPI app.
Uri upiPayUri(int amount, String note) => Uri(
  scheme: 'upi',
  host: 'pay',
  queryParameters: {
    'pa': upiId,
    'pn': upiName,
    'am': '$amount',
    'cu': 'INR',
    'tn': note,
  },
);

enum Access {
  /// Role never pays.
  free,

  /// Inside the free trial.
  trial,

  /// Paid for, or a payment is waiting for the admin's check.
  paid,

  /// Trial over and nothing paid.
  expired,
}

class Subscription {
  const Subscription({
    required this.role,
    this.trialEndsAt,
    this.paidUntil,
    this.pending = false,
  });

  final UserRole role;
  final DateTime? trialEndsAt;
  final DateTime? paidUntil;

  /// A UPI payment was sent and the admin has not checked it yet.
  /// The user keeps full use meanwhile.
  final bool pending;

  int? get price => yearlyPrice(role);

  Access accessAt(DateTime now) {
    if (price == null) return Access.free;
    if (paidUntil != null && paidUntil!.isAfter(now)) return Access.paid;
    if (trialEndsAt != null && trialEndsAt!.isAfter(now)) return Access.trial;
    if (pending) return Access.paid;
    return Access.expired;
  }

  /// Whole days left in the trial (rounded up), 0 when over.
  int trialDaysLeft(DateTime now) {
    if (trialEndsAt == null || !trialEndsAt!.isAfter(now)) return 0;
    return (trialEndsAt!.difference(now).inHours / 24).ceil();
  }
}

class Payment {
  const Payment({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.amount,
    required this.upiRef,
    required this.at,
  });
  final String id;
  final String name;
  final String phone;
  final UserRole role;
  final int amount;
  final String upiRef;
  final DateTime at;
}

class PaymentException implements Exception {
  const PaymentException(this.reason);

  /// 'ref' (bad or reused UPI reference) or 'other'.
  final String reason;
}

/// UPI reference numbers are 12 digits; some apps show letters too.
bool validUpiRef(String s) => RegExp(r'^[A-Za-z0-9]{6,40}$').hasMatch(s.trim());

abstract class BillingRepository {
  /// The signed-in user's plan. Starts the trial on the first call.
  Future<Subscription> mine(Profile me);

  /// The user paid by UPI and typed the reference number.
  Future<void> submitPayment(Profile me, String upiRef);

  /// Admin: payments waiting for a check, oldest first.
  Future<List<Payment>> pending();

  /// Admin: approve (adds one year) or reject a payment.
  Future<void> decide(String paymentId, {required bool approve});

  /// Google Play subscription bought: the server checks [token] with
  /// Google and sets the paid-until date. Throws [PaymentException].
  Future<void> verifyPlay(Profile me, String productId, String token);

  /// Re-checks the user's Play subscription with Google (renewals,
  /// cancellations). Does nothing for users who never bought on Play.
  Future<void> refreshPlay();
}

/// Demo: everything in memory. [clock] lets tests move time.
class DemoBillingRepository implements BillingRepository {
  DemoBillingRepository({DateTime Function()? clock})
    : clock = clock ?? DateTime.now;

  /// Play tokens already used, by user id.
  final Map<String, String> playTokens = {};

  final DateTime Function() clock;
  final Map<String, ({DateTime trialEnds, DateTime? paidUntil})> _subs = {};
  final List<(Profile, Payment)> _pending = [];
  final Set<String> _usedRefs = {};

  /// Demo phone whose trial is already over, to show the plan screen.
  static const expiredPhone = '9000000099';

  /// Tests and demos: end someone's trial now.
  void endTrial(String userId) {
    final s = _subs[userId];
    if (s != null) {
      _subs[userId] = (trialEnds: clock(), paidUntil: s.paidUntil);
    }
  }

  @override
  Future<Subscription> mine(Profile me) async {
    final days = trialDays(me.role);
    if (days == null) return Subscription(role: me.role);
    final over = me.phone.replaceAll(RegExp(r'\D'), '').endsWith(expiredPhone);
    final s = _subs.putIfAbsent(
      me.id,
      () => (
        trialEnds: clock().add(Duration(days: over ? -1 : days)),
        paidUntil: null,
      ),
    );
    return Subscription(
      role: me.role,
      trialEndsAt: s.trialEnds,
      paidUntil: s.paidUntil,
      pending: _pending.any((p) => p.$1.id == me.id),
    );
  }

  @override
  Future<void> submitPayment(Profile me, String upiRef) async {
    final ref = upiRef.trim();
    if (!validUpiRef(ref) || _usedRefs.contains(ref)) {
      throw const PaymentException('ref');
    }
    final price = yearlyPrice(me.role);
    if (price == null) throw const PaymentException('other');
    _usedRefs.add(ref);
    _pending.add((
      me,
      Payment(
        id: 'pay-${_usedRefs.length}',
        name: me.name,
        phone: me.phone,
        role: me.role,
        amount: price,
        upiRef: ref,
        at: clock(),
      ),
    ));
  }

  @override
  Future<List<Payment>> pending() async => [for (final p in _pending) p.$2];

  @override
  Future<void> decide(String paymentId, {required bool approve}) async {
    final i = _pending.indexWhere((p) => p.$2.id == paymentId);
    if (i < 0) return;
    final (who, pay) = _pending.removeAt(i);
    if (!approve) {
      _usedRefs.remove(pay.upiRef);
      return;
    }
    final now = clock();
    final s = _subs[who.id] ?? (trialEnds: now, paidUntil: null);
    var from = now;
    if (s.trialEnds.isAfter(from)) from = s.trialEnds;
    if (s.paidUntil != null && s.paidUntil!.isAfter(from)) from = s.paidUntil!;
    _subs[who.id] = (
      trialEnds: s.trialEnds,
      paidUntil: DateTime(from.year + 1, from.month, from.day, from.hour),
    );
  }

  @override
  Future<void> verifyPlay(Profile me, String productId, String token) async {
    if (token.isEmpty) throw const PaymentException('other');
    _playPaid(me, token);
  }

  @override
  Future<void> refreshPlay() async {}
}

extension on DemoBillingRepository {
  void _playPaid(Profile me, String token) {
    final owner = playTokens[token];
    if (owner != null && owner != me.id) throw const PaymentException('other');
    playTokens[token] = me.id;
    final now = clock();
    final s = _subs[me.id] ?? (trialEnds: now, paidUntil: null);
    _subs[me.id] = (
      trialEnds: s.trialEnds,
      paidUntil: DateTime(now.year + 1, now.month, now.day, now.hour),
    );
  }
}

class SupabaseBillingRepository implements BillingRepository {
  SupabaseBillingRepository(this._db);
  final SupabaseClient _db;

  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.parse(v as String).toLocal();

  @override
  Future<Subscription> mine(Profile me) async {
    final j = await _db.rpc('my_subscription') as Map<String, dynamic>;
    if (j['free'] == true) return Subscription(role: me.role);
    return Subscription(
      role: me.role,
      trialEndsAt: _date(j['trial_ends_at']),
      paidUntil: _date(j['paid_until']),
      pending: j['pending'] == true,
    );
  }

  @override
  Future<void> submitPayment(Profile me, String upiRef) async {
    if (!validUpiRef(upiRef)) throw const PaymentException('ref');
    try {
      await _db.rpc('submit_payment', params: {'p_ref': upiRef.trim()});
    } on PostgrestException catch (e) {
      throw PaymentException(e.message.contains('ref') ? 'ref' : 'other');
    }
  }

  @override
  Future<List<Payment>> pending() async {
    final rows = await _db.rpc('admin_pending_payments') as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        Payment(
          id: r['id'] as String,
          name: r['name'] as String,
          phone: r['phone'] as String,
          role: UserRoleX.fromDb(r['role'] as String) ?? UserRole.planter,
          amount: (r['amount'] as num).toInt(),
          upiRef: r['upi_ref'] as String,
          at: _date(r['created_at'])!,
        ),
    ];
  }

  @override
  Future<void> decide(String paymentId, {required bool approve}) => _db.rpc(
    'admin_decide_payment',
    params: {'p_id': paymentId, 'p_approve': approve},
  );

  @override
  Future<void> verifyPlay(Profile me, String productId, String token) async {
    try {
      final r = await _db.functions.invoke(
        'verify-play-purchase',
        body: {'productId': productId, 'token': token},
      );
      final j = r.data;
      if (j is! Map || j['ok'] != true) throw const PaymentException('other');
    } on FunctionException {
      throw const PaymentException('other');
    }
  }

  @override
  Future<void> refreshPlay() async {
    try {
      await _db.functions.invoke(
        'verify-play-purchase',
        body: {'refresh': true},
      );
    } catch (_) {}
  }
}
